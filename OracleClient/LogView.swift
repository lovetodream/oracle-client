//
//  LogView.swift
//  OracleClient
//
//  Created by Timo Zacherl on 16.04.26.
//

import SwiftUI

struct LogView: View {
    var logs: String

    var body: some View {
        VStack {
            Text(logs)
        }
        .monospaced()
        .textSelection(.enabled)
    }
}

#Preview {
    LogView(logs: "Hello\nWorld")
}
