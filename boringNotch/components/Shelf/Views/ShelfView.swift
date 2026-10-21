//
//  ShelfItemView.swift
//  boringNotch
//
//  Created by Alexander on 2025-09-24.
//

import SwiftUI
import AppKit
import DraglyKit

struct ShelfView: View {
    @EnvironmentObject var vm: BoringViewModel
    @StateObject var tvm = ShelfStateViewModel.shared
    @StateObject var selection = ShelfSelectionModel.shared
    @StateObject private var quickLookService = QuickLookService()
    @State private var convertSources: [URL] = []
    @State private var hideConvertTask: Task<Void, Never>?
    private let conversions = ConversionCoordinator.shared
    private let spacing: CGFloat = 8

    var body: some View {
        HStack(spacing: 12) {
            // AirDrop, Convert and the shelf share the width equally.
            FileShareView()
                .frame(maxWidth: .infinity)
                .environmentObject(vm)
            // Convert sits left of the shelf: the shelf's scroll content extends past its visible bounds
            // to the right and would otherwise cover the card for drag hit-testing.
            ConvertDropTargets(
                formats: FormatCatalog.targets(for: convertSources),
                isTargeted: $vm.convertZoneTargeting,
                onDrop: convert)
            // SwiftUI's onDrop only fired near the panel's right edge here, so the drop target is AppKit's.
            panel
                .frame(maxWidth: .infinity)
                .windowDropTarget(
                    types: [.fileURL, .URL, .string, .png, .tiff],
                    operation: { _ in selection.isDragging ? [] : .copy },
                    onUpdate: { vm.dragDetectorTargeting = $0 != nil },
                    onDrop: { _, pasteboard in handleDrop(pasteboard) })
        }
        .onAppear { updateConvertSources(isDragging: vm.anyDropZoneTargeting) }
        .onChange(of: vm.anyDropZoneTargeting) { _, isDragging in
            updateConvertSources(isDragging: isDragging)
        }
        // Bind Quick Look to shelf selection
        .onChange(of: selection.selectedIDs) {
            updateQuickLookSelection()
        }
        .quickLookPresenter(using: quickLookService)
    }
    
    private func handleDrop(_ pasteboard: NSPasteboard) -> Bool {
        guard !selection.isDragging else { return false }
        let providers = itemProviders(from: pasteboard)
        guard !providers.isEmpty else { return false }
        vm.dropEvent = true
        ShelfStateViewModel.shared.load(providers)
        return true
    }

    /// Files and links first, then plain text, then raw image data, in the order ShelfDropService prefers.
    private func itemProviders(from pasteboard: NSPasteboard) -> [NSItemProvider] {
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL], !urls.isEmpty {
            return urls.map { NSItemProvider(object: $0 as NSURL) }
        }
        if let text = pasteboard.string(forType: .string) {
            return [NSItemProvider(object: text as NSString)]
        }
        for type in [NSPasteboard.PasteboardType.png, .tiff] {
            if let data = pasteboard.data(forType: type) {
                return [NSItemProvider(item: data as NSData, typeIdentifier: type.rawValue)]
            }
        }
        return []
    }
    
    private var clearButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tvm.removeAll() }
        } label: {
            Label("Clear", systemImage: "xmark")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.white.opacity(0.12), in: Capsule())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white.opacity(0.8))
        .offset(x: 8, y: -10)
        .help("Remove all items from the shelf")
    }

    private func updateConvertSources(isDragging: Bool) {
        hideConvertTask?.cancel()
        if isDragging {
            convertSources = DroppedFiles.inCurrentDrag()
            return
        }
        // Moving between drop zones briefly reports no target; wait before forgetting the dragged files.
        hideConvertTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            convertSources = []
        }
    }

    private func convert(_ format: OutputFormat, urls: [URL]) {
        vm.dropEvent = true
        Task {
            let result = await conversions.convert(urls, to: format)
            tvm.addConversionResult(result)
        }
    }

    private func updateQuickLookSelection() {
        guard quickLookService.isQuickLookOpen && !selection.selectedIDs.isEmpty else { return }
        
        let selectedItems = selection.selectedItems(in: tvm.items)
        let urls: [URL] = selectedItems.compactMap { item in
            if let fileURL = item.fileURL {
                return fileURL
            }
            if case .link(let url) = item.kind {
                return url
            }
            return nil
        }
        
        if !urls.isEmpty {
            quickLookService.updateSelection(urls: urls)
        }
    }

    var panel: some View {
        RoundedRectangle(cornerRadius: 16)
            .stroke(
                vm.dragDetectorTargeting
                    ? Color.accentColor.opacity(0.9)
                    : Color.white.opacity(0.1),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10])
            )
            .overlay {
                content
                    .padding()
            }
            .transaction { transaction in
                transaction.animation = vm.animation
            }
            .contentShape(Rectangle())
            .onTapGesture { selection.clear() }
    }

    var content: some View {
        Group {
            if tvm.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray.and.arrow.down")
                        .symbolVariant(.fill)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.white, .gray)
                        .imageScale(.large)
                    
                    Text("Drop files here")
                        .foregroundStyle(.gray)
                        .font(.system(.title3, design: .rounded))
                        .fontWeight(.medium)
                }
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: spacing) {
                        ForEach(tvm.items) { item in
                            ShelfItemView(item: item)
                                .environmentObject(quickLookService)
                        }
                    }
                }
                .padding(-spacing)
                .scrollIndicators(.never)
                .overlay(alignment: .topTrailing) { clearButton }
            }
        }
        .onAppear {
            ShelfStateViewModel.shared.cleanupInvalidItems()
        }
    }
}
