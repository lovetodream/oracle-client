//
//  OracleConnectionManager.swift
//  OracleClient
//
//  Created by Timo Zacherl on 16.04.26.
//

import Logging
import OracleNIO
import SwiftUI

@Observable
final class OracleConnectionManager {
    var configuration: OracleConnection.Configuration?
    var connection: OracleConnection?
    var id = 0

    var logs: String = ""

    func connect(using configuration: OracleConnection.Configuration) async {
        self.id += 1
        self.configuration = configuration
        self.logs.removeAll(keepingCapacity: true)
        do {
            var logger = Logger(label: "Connection-\(self.id)")
            if configuration._ioTracingEnabled == true {
                logger.logLevel = .trace
            }
            self.connection = try await OracleConnection.connect(
                configuration: configuration,
                id: self.id,
                logger: logger
            )
        } catch {
            self.write("Failed to connect: \(String(reflecting: error))")
        }
    }

    func close() async {
        do {
            try await self.connection?.close()
            self.connection = nil
        } catch {
            self.write("Failed to close: \(String(reflecting: error))")
        }
    }

    struct LogHandler: Logging.LogHandler {
        private let stream: any (Sendable & TextOutputStream)
        private let label: String

        /// Get the log level configured for this `Logger`.
        ///
        /// > Note: Changing the log level threshold for a logger only affects the instance of the `Logger` where you change it.
        /// > It is acceptable for logging backends to have some form of global log level override
        /// > that affects multiple or even all loggers. This means a change in `logLevel` to one `Logger` might in
        /// > certain cases have no effect.
        public var logLevel: Logger.Level = .info

        /// The metadata provider.
        public var metadataProvider: Logger.MetadataProvider?

        private var prettyMetadata: String?
        /// Get or set the entire metadata storage as a dictionary.
        public var metadata = Logger.Metadata() {
            didSet {
                self.prettyMetadata = self.prettify(self.metadata)
            }
        }

        /// Add, change, or remove a logging metadata item.
        ///
        /// > Note: Changing the logging metadata only affects the instance of the `Logger` where you change it.
        public subscript(metadataKey metadataKey: String) -> Logger.Metadata.Value? {
            get {
                self.metadata[metadataKey]
            }
            set {
                self.metadata[metadataKey] = newValue
            }
        }

        init(stream: any (Sendable & TextOutputStream), label: String) {
            self.stream = stream
            self.label = label
        }

        /// Log a message using the log level and source that you provide.
        ///
        /// - parameters:
        ///    - event: The log event containing the level, message, metadata, and source location.
        public func log(event: LogEvent) {
            let effectiveMetadata = LogHandler.prepareMetadata(
                base: self.metadata,
                provider: self.metadataProvider,
                explicit: event.metadata,
                error: event.error,
            )

            let prettyMetadata: String?
            if let effectiveMetadata = effectiveMetadata {
                prettyMetadata = self.prettify(effectiveMetadata)
            } else {
                prettyMetadata = self.prettyMetadata
            }

            var stream = self.stream
            stream.write(
                "\(self.timestamp()) \(event.level)\(self.label.isEmpty ? "" : " ")\(self.label):\(prettyMetadata.map { " \($0)" } ?? "") [\(event.source)] \(event.message)\n"
            )
        }

        @available(*, deprecated, renamed: "log(event:)")
        public func log(
            level: Logger.Level,
            message: Logger.Message,
            metadata: Logger.Metadata?,
            source: String,
            file: String,
            function: String,
            line: UInt
        ) {
            self.log(
                event: LogEvent(
                    level: level,
                    message: message,
                    metadata: metadata,
                    source: source,
                    file: file,
                    function: function,
                    line: line
                )
            )
        }

        internal static func prepareMetadata(
            base: Logger.Metadata,
            provider: Logger.MetadataProvider?,
            explicit: Logger.Metadata?,
            error: (any Error)?,
        ) -> Logger.Metadata? {
            var metadata = base

            let provided = provider?.get() ?? [:]

            guard !provided.isEmpty || !((explicit ?? [:]).isEmpty) || error != nil else {
                // all per-log-statement values are empty
                return nil
            }

            if !provided.isEmpty {
                metadata.merge(provided, uniquingKeysWith: { _, provided in provided })
            }

            if let explicit = explicit, !explicit.isEmpty {
                metadata.merge(explicit, uniquingKeysWith: { _, explicit in explicit })
            }

            if let error {
                metadata["error.message"] = "\(error)"
                metadata["error.type"] = "\(String(reflecting: type(of: error)))"
            }

            return metadata
        }

        private func prettify(_ metadata: Logger.Metadata) -> String? {
            if metadata.isEmpty {
                return nil
            } else {
                return metadata.lazy.sorted(by: { $0.key < $1.key }).map { "\($0)=\($1)" }.joined(separator: " ")
            }
        }

        private func timestamp() -> String {
            var buffer = [Int8](repeating: 0, count: 255)
            var timestamp = time(nil)
            guard let localTime = localtime(&timestamp) else {
                return "<unknown>"
            }
            strftime(&buffer, buffer.count, "%Y-%m-%dT%H:%M:%S%z", localTime)
            return buffer.withUnsafeBufferPointer {
                $0.withMemoryRebound(to: CChar.self) {
                    String(cString: $0.baseAddress!)
                }
            }
        }
    }
}

extension OracleConnectionManager: TextOutputStream {
    func write(_ string: String) {
        self.logs.append("\(string)\n")
    }
}
