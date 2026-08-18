/// X Credit Union — remote deposit capture (demo).
/// Camera/library images never leave the device except as base64 into the mock store.
import SwiftUI
import PhotosUI
import UIKit
import UniformTypeIdentifiers

struct DepositView: View {
    @Environment(AppState.self) private var app
    @State private var accountId = ""
    @State private var amountText = ""
    @State private var endorsed = false
    @State private var front: Data?
    @State private var back: Data?
    @State private var frontItem: PhotosPickerItem?
    @State private var backItem: PhotosPickerItem?
    @State private var error: String?
    @State private var success: ConfirmationResponse?
    @State private var used = 0
    @State private var showHistory = false
    @State private var showReview = false
    @State private var showCameraFront = false
    @State private var showCameraBack = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DemoBanner(compact: true)
                    if let success {
                        FlowSuccessView(
                            title: success.status == RailStatus.rejected.rawValue ? "Deposit rejected" : "Check submitted",
                            message: success.status == RailStatus.rejected.rawValue
                                ? (success.deposit?.rejectionReason ?? "The check was rejected in this demo.")
                                : "Funds availability in this demo: up to $200.00 immediately; remainder next business day. Not a real Reg CC disclosure.",
                            confirmation: success.confirmation,
                            doneTitle: "Done"
                        ) {
                            self.success = nil
                            amountText = ""
                            front = nil
                            back = nil
                            endorsed = false
                            Task { await loadUsed() }
                        }
                    } else {
                        form
                    }
                }
                .padding()
            }
            .background(XCUTheme.background.ignoresSafeArea())
            .navigationTitle("Deposit")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("History") { showHistory = true } } }
            .sheet(isPresented: $showHistory) { DepositHistoryView() }
            .sheet(isPresented: $showCameraFront) {
                CameraPicker { front = $0 }
            }
            .sheet(isPresented: $showCameraBack) {
                CameraPicker { back = $0 }
            }
            .task {
                if accountId.isEmpty {
                    accountId = app.accounts.first(where: { $0.kind.allowsDeposit })?.id ?? ""
                }
                await loadUsed()
            }
        }
        .onAppear { app.ping() }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            LabeledField(title: "Deposit to") {
                Picker("Account", selection: $accountId) {
                    ForEach(app.accounts.filter { $0.kind.allowsDeposit }) { account in
                        Text("\(account.name) · \(account.shareId)").tag(account.id)
                    }
                }
            }
            AmountField(text: $amountText)
            VStack(alignment: .leading, spacing: 8) {
                Text("Endorsement")
                    .font(.subheadline.weight(.semibold))
                Text("Endorse the back: your signature and “For mobile deposit only to X Credit Union”.")
                    .font(.footnote)
                    .foregroundStyle(XCUTheme.muted)
                Toggle("I endorsed the check", isOn: $endorsed)
            }
            imageRow(title: "Front of check", data: front, picker: $frontItem, camera: $showCameraFront)
            imageRow(title: "Back of check", data: back, picker: $backItem, camera: $showCameraBack)
            limitsBox
            ErrorText(message: error)
            PrimaryButton(title: "Review deposit", enabled: endorsed) {
                error = TransferValidator.validateDeposit(
                    amount: Money.parse(amountText),
                    dailyUsedCents: used,
                    dailyLimitCents: MockStore.shared.dailyDepositLimitCents
                )
                if front == nil || back == nil { error = "Front and back photos are required." }
                if error == nil { showReview = true }
            }
            .sheet(isPresented: $showReview) { review }
        }
        .onChange(of: frontItem) { _, item in
            Task { front = await loadData(item) }
        }
        .onChange(of: backItem) { _, item in
            Task { back = await loadData(item) }
        }
    }

    private var limitsBox: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Demo limits")
                .font(.subheadline.weight(.semibold))
            Text("Daily limit \(Money(cents: MockStore.shared.dailyDepositLimitCents).formatted()). Used today \(Money(cents: used).formatted()).")
            Text("Funds availability (demo copy, not a real Reg CC disclosure): first $200.00 may be available immediately; the rest the next business day.")
                .font(.footnote)
                .foregroundStyle(XCUTheme.muted)
        }
        .padding()
        .background(XCUTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func imageRow(title: String, data: Data?, picker: Binding<PhotosPickerItem?>, camera: Binding<Bool>) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.subheadline.weight(.semibold))
            HStack {
                PhotosPicker(selection: picker, matching: .images) {
                    Label(data == nil ? "Photo library" : "Replace from library", systemImage: "photo")
                        .frame(minHeight: 44)
                }
                Button {
                    camera.wrappedValue = true
                } label: {
                    Label("Camera", systemImage: "camera")
                        .frame(minHeight: 44)
                }
            }
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 80)
                    .accessibilityLabel("\(title) captured")
            }
        }
    }

    private var review: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                DemoBanner(compact: true)
                Text("Amount \(Money.parse(amountText)?.formatted() ?? "")")
                Text("To \(app.accounts.first(where: { $0.id == accountId })?.name ?? "")")
                Text("Endorsed: yes")
                PrimaryButton(title: "Submit check") {
                    Task { await submit() }
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Review")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showReview = false } } }
        }
        .presentationDetents([.medium])
    }

    private func loadData(_ item: PhotosPickerItem?) async -> Data? {
        guard let item else { return nil }
        if let wrapped = try? await item.loadTransferable(type: PickedImage.self) {
            return wrapped.data
        }
        return try? await item.loadTransferable(type: Data.self)
    }

    private func loadUsed() async {
        used = (try? MockStore.shared.dailyDepositUsed(token: app.requireToken())) ?? 0
    }

    @MainActor
    private func submit() async {
        do {
            guard let amount = Money.parse(amountText), let front, let back else { return }
            let response = try await app.api.createDeposit(
                token: app.requireToken(),
                accountId: accountId,
                amountCents: amount.cents,
                front: front,
                back: back
            )
            showReview = false
            success = response
            try? await app.refreshAll()
        } catch {
            self.error = error.localizedDescription
            showReview = false
        }
    }
}

struct DepositHistoryView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var items: [CheckDeposit] = []

    var body: some View {
        NavigationStack {
            List(items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.accountName)
                        Spacer()
                        Text(Money(cents: item.amountCents).formatted()).font(.body.monospacedDigit())
                    }
                    StatusChip(status: item.status)
                    Text(item.confirmation).font(.caption.monospaced())
                    if let reason = item.rejectionReason {
                        Text(reason).font(.caption).foregroundStyle(XCUTheme.brandRed)
                    }
                }
            }
            .navigationTitle("Deposit history")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { items = (try? await app.api.deposits(token: app.requireToken())) ?? [] }
        }
    }
}

/// Loads library images as JPEG data for the mock deposit API.
struct PickedImage: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            PickedImage(data: data)
        } exporting: { value in
            value.data
        }
    }
}

/// UIKit camera wrapper. Simulator without a camera falls back to the photo library picker.
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            picker.sourceType = .camera
        } else {
            picker.sourceType = .photoLibrary
        }
        picker.accessibilityLabel = "Capture check photo"
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.7) {
                parent.onImage(data)
            }
            parent.dismiss()
        }
    }
}
