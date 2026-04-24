import MessageUI
import PhotosUI
import SwiftUI

struct FeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var subject = ""
    @State private var detail = ""
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var attachedImages: [UIImage] = []
    @State private var showMailUnavailable = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Subject")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.secondary)
                        TextField("What's this about?", text: $subject)
                            .textFieldStyle(.plain)
                            .font(.system(size: 16, weight: .regular))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(
                                Color.gray.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.secondary)
                        TextEditor(text: $detail)
                            .font(.system(size: 16, weight: .regular))
                            .frame(minHeight: 140)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                Color.gray.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Screenshots")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(attachedImages.count)/3")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.tertiary)
                        }

                        HStack(spacing: 12) {
                            ForEach(Array(attachedImages.enumerated()), id: \.offset) { index, image in
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 80, height: 80)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    Button {
                                        attachedImages.remove(at: index)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 22, height: 22)
                                            .background(.black.opacity(0.6), in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 6, y: -6)
                                }
                            }

                            if attachedImages.count < 3 {
                                PhotosPicker(
                                    selection: $selectedItems,
                                    maxSelectionCount: 3 - attachedImages.count,
                                    matching: .images
                                ) {
                                    VStack(spacing: 6) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundStyle(.secondary)
                                        Text("Add")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .frame(width: 80, height: 80)
                                    .background(
                                        Color.gray.opacity(0.08),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(
                                                style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])
                                            )
                                            .foregroundStyle(Color.gray.opacity(0.2))
                                    }
                                }
                                .onChange(of: selectedItems) { _, items in
                                    loadImages(from: items)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
            }
            .background(AppBackground().ignoresSafeArea())
            .navigationTitle("Send Feedback")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Send") { sendFeedback() }
                        .fontWeight(.semibold)
                        .disabled(subject.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("Mail Not Available", isPresented: $showMailUnavailable) {
                Button("OK") {}
            } message: {
                Text("Please set up a mail account in Settings, or email amogh.js@shansan.com directly.")
            }
        }
    }

    private func loadImages(from items: [PhotosPickerItem]) {
        for item in items {
            item.loadTransferable(type: Data.self) { result in
                if case .success(let data) = result, let data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        if attachedImages.count < 3 {
                            attachedImages.append(image)
                        }
                    }
                }
            }
        }
        selectedItems = []
    }

    private func sendFeedback() {
        guard MFMailComposeViewController.canSendMail() else {
            showMailUnavailable = true
            return
        }

        let mailVC = MFMailComposeViewController()
        mailVC.setToRecipients(["amogh.js@shansan.com"])
        mailVC.setSubject("[Cutback Feedback] \(subject)")
        mailVC.setMessageBody(detail, isHTML: false)

        for (index, image) in attachedImages.enumerated() {
            if let data = image.jpegData(compressionQuality: 0.8) {
                mailVC.addAttachmentData(data, mimeType: "image/jpeg", fileName: "screenshot_\(index + 1).jpg")
            }
        }

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            var topVC = rootVC
            while let presented = topVC.presentedViewController {
                topVC = presented
            }
            topVC.present(mailVC, animated: true)
        }
    }
}
