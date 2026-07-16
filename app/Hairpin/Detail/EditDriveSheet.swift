import SwiftUI
import SwiftData

struct EditDriveSheet: View {
    @Bindable var drive: Drive
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Drive title", text: $drive.title)
                        .accessibilityIdentifier("driveTitleField")
                }
                Section("Notes") {
                    TextField("How was the drive?", text: $drive.notes, axis: .vertical)
                        .lineLimit(4...10)
                        .accessibilityIdentifier("driveNotesField")
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Edit Drive")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .dismissKeyboardOnTap()
        .presentationDetents([.medium])
    }
}
