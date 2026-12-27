import SwiftUI
import UIKit

struct RepoFileEditorSheet: View {
    @ObservedObject var vm: DeployViewModel
    let initialFile: EditableGitHubFile
    @Environment(\.dismiss) private var dismiss

    @State private var draftContent: String = ""
    @State private var commitMessage: String = ""
    @State private var hasLoaded: Bool = false

    private var lineCount: Int {
        draftContent.isEmpty ? 0 : draftContent.components(separatedBy: .newlines).count
    }

    private var isModified: Bool {
        draftContent != initialFile.content || initialFile.isNewFile
    }

    var body: some View {
        NavigationView {
            ZStack {
                ZeroTheme.bgOuter.ignoresSafeArea()

                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: initialFile.isNewFile ? "doc.badge.plus" : "pencil.and.outline")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(ZeroTheme.cyan)
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(initialFile.path)
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text("\(initialFile.repoFullName) · \(initialFile.branch) · \(lineCount) dòng")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(ZeroTheme.textMuted)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button(action: {
                            let wrapped = "===== \(initialFile.path) (\(initialFile.repoFullName)@\(initialFile.branch)) =====\n\(draftContent)"
                            UIPasteboard.general.string = wrapped
                            ZeroHaptics.success()
                            vm.showToast("✓ Đã copy \(initialFile.fileName) gửi AI!", kind: .ok, duration: 2.2)
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.system(size: 10.5))
                                Text("Copy AI")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            }
                            .foregroundColor(ZeroTheme.cyan)
                            .padding(.horizontal, 9)
                            .frame(height: 28)
                            .background(ZeroTheme.bgBtnPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(ZeroTheme.cyan.opacity(0.45), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 8)

                    TextEditor(text: $draftContent)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .background(ZeroTheme.bgInner)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isModified ? ZeroTheme.cyan.opacity(0.55) : ZeroTheme.hairline, lineWidth: 1)
                        )
                        .padding(.horizontal, 14)

                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "text.bubble")
                                .font(.system(size: 11.5))
                                .foregroundColor(ZeroTheme.textMuted)
                            TextField("Lời nhắn commit...", text: $commitMessage)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .tint(ZeroTheme.cyan)
                                .autocorrectionDisabled(true)
                        }
                        .padding(.horizontal, 11)
                        .frame(height: 36)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(ZeroTheme.hairline, lineWidth: 1))

                        Button(action: {
                            var updated = initialFile
                            updated.content = draftContent
                            let msg = commitMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                            vm.saveEditedGitHubFile(updated, commitMessage: msg) {
                                dismiss()
                            }
                        }) {
                            HStack(spacing: 7) {
                                if vm.isSavingEditorFile {
                                    LiveSpinArc(color: ZeroTheme.green, size: 12)
                                } else {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 13))
                                }
                                Text(vm.isSavingEditorFile
                                     ? "Đang lưu & commit lên GitHub..."
                                     : (initialFile.isNewFile ? "Tạo Tệp & Commit Ngay" : "Lưu & Commit lên \(initialFile.branch)"))
                                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            }
                            .foregroundColor(ZeroTheme.green)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(ZeroTheme.badgeGreenBg)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(ZeroTheme.green.opacity(0.55), lineWidth: 1)
                            )
                        }
                        .buttonStyle(ZeroScaleButtonStyle())
                        .disabled(vm.isSavingEditorFile || !isModified)
                        .opacity(isModified ? 1.0 : 0.55)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                }
            }
            .navigationTitle(initialFile.fileName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Đóng") { dismiss() }
                        .foregroundColor(ZeroTheme.textMuted)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        if let clip = UIPasteboard.general.string, !clip.isEmpty {
                            ZeroHaptics.light()
                            draftContent = clip
                            vm.showToast("✓ Đã dán thay thế nội dung tệp", kind: .info, duration: 1.8)
                        }
                    }) {
                        Text("Dán Đè")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.amber)
                    }
                }
            }
            .onAppear {
                if !hasLoaded {
                    draftContent = initialFile.content
                    commitMessage = initialFile.isNewFile
                        ? "Create \(initialFile.fileName) via ZERO DEPLOY v10"
                        : "Update \(initialFile.fileName) via ZERO DEPLOY v10"
                    hasLoaded = true
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
