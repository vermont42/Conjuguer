//
//  RelatedVerbListView.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import SwiftUI

struct RelatedVerbListView: View {
  let root: String
  let verbs: [Verb]

  var body: some View {
    VerbListPage(verbs: verbs, source: .related, identifierPrefix: "related_list")
      .navigationTitle(L.VerbView.builtOn(root))
      .recordsAppearance(as: RelatedVerbListView.self)
  }
}
