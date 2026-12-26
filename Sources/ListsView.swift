import SwiftUI

struct ListsView: View {
    @EnvironmentObject private var store: ListStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.lists) { list in
                        HStack {
                            Button {
                                store.selectedID = list.id
                                dismiss()
                            } label: {
                                HStack {
                                    Image(systemName: list.id == store.selectedID ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(Palette.purple)
                                    VStack(alignment: .leading) {
                                        Text(list.title).font(.headline).foregroundStyle(.primary)
                                        Text(verbatim: Draw.namesLabel(list.names.count)).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            NavigationLink {
                                EditListView(list: list)
                            } label: {
                                Text("עריכה").foregroundStyle(Palette.purple)
                            }
                            .fixedSize()
                        }
                    }
                    .onDelete(perform: store.delete)
                } footer: {
                    Text("מחיקה: להחליק את השורה הצידה. הרשימות נשמרות במכשיר בלבד.")
                }
                Section {
                    NavigationLink {
                        EditListView(list: NameList(title: "", names: []))
                    } label: {
                        Label("רשימה חדשה", systemImage: "plus.circle.fill")
                    }
                }
            }
            .tint(Palette.purple)
            .navigationTitle("הרשימות שלי")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } }
            }
        }
    }
}

struct EditListView: View {
    @EnvironmentObject private var store: ListStore
    @Environment(\.dismiss) private var dismiss
    let list: NameList
    @State private var title: String
    @State private var text: String
    @FocusState private var titleFocused: Bool
    @FocusState private var textFocused: Bool

    init(list: NameList) {
        self.list = list
        _title = State(initialValue: list.title)
        _text = State(initialValue: list.names.joined(separator: "\n"))
    }

    var body: some View {
        let names = Draw.parseNames(text)
        Form {
            Section("שם הרשימה") {
                TextField("למשל: כיתה ו׳", text: $title)
                    .focused($titleFocused)
            }
            Section {
                TextEditor(text: $text)
                    .focused($textFocused)
                    .frame(minHeight: 220)
                    .accessibilityLabel("שמות")
            } header: {
                Text("שמות")
            } footer: {
                Text(verbatim: "אפשר להדביק הרבה שמות יחד: שם בכל שורה, או עם פסיקים. \(Draw.namesLabel(names.count)) (עד \(Draw.maxNames)).")
            }
        }
        .navigationTitle(list.names.isEmpty ? "רשימה חדשה" : "עריכת רשימה")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("שמירה") {
                    var updated = list
                    let trimmed = title.trimmingCharacters(in: .whitespaces)
                    updated.title = trimmed.isEmpty ? "רשימה \(store.lists.count + 1)" : trimmed
                    updated.names = names
                    store.upsert(updated)
                    dismiss()
                }
                .disabled(names.isEmpty)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("סיום הקלדה") {
                    titleFocused = false
                    textFocused = false
                }
            }
        }
    }
}
