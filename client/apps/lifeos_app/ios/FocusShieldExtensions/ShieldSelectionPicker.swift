import FamilyControls
import SwiftUI

/// Observable draft backing the system `FamilyActivityPicker` (the only
/// source of `ApplicationToken` / `WebDomainToken` sets on iOS).
@MainActor
final class ShieldSelectionDraft: ObservableObject {
  @Published var selection: FamilyActivitySelection

  init(initialData: Data?) {
    if
      let data = initialData,
      let decoded = try? JSONDecoder().decode(
        FamilyActivitySelection.self,
        from: data
      )
    {
      selection = decoded
    } else {
      selection = FamilyActivitySelection()
    }
  }
}

/// Presented from `FocusShieldServiceHost.presentShieldSelectionPicker()`
/// so the user chooses which apps and web domains the Laser Mode shield
/// blocks (Doc 02 §2.2-11).
@MainActor
struct ShieldSelectionPickerView: View {
  @ObservedObject var draft: ShieldSelectionDraft
  let onDone: (FamilyActivitySelection) -> Void

  var body: some View {
    if #available(iOS 16.0, *) {
      NavigationStack {
        picker
      }
    } else {
      NavigationView {
        picker
      }
      .navigationViewStyle(.stack)
    }
  }

  private var picker: some View {
    FamilyActivityPicker(selection: $draft.selection)
      .navigationTitle("Apps to shield")
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") {
            onDone(draft.selection)
          }
        }
      }
  }
}
