//
//  SummaryMetric.swift
//  Simple Layout
//
//  Created by George Babichev on 6/6/26.
//

import SwiftUI

struct SummaryMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .frame(minWidth: 92, alignment: .leading)
    }
}
