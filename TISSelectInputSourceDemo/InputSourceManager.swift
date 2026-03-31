import AppKit
import Carbon
import Combine
import Foundation
import KeyboardShortcuts

struct InputSourceItem: Identifiable, Hashable {
    let id: String
    let localizedName: String
    let languages: [String]

    var languageSummary: String {
        guard !languages.isEmpty else {
            return "Keyboard input source"
        }

        return languages.joined(separator: ", ")
    }
}

@MainActor
final class InputSourceManager: ObservableObject {
    @Published private(set) var inputSources: [InputSourceItem] = []
    @Published private(set) var currentSourceID: String?
    @Published private(set) var statusMessage: String?

    private var registeredSourceIDs = Set<String>()
    private var selectionObserver: NSObjectProtocol?

    init() {
        refresh()
        observeSelectionChanges()
    }

    deinit {
        if let selectionObserver {
            DistributedNotificationCenter.default().removeObserver(selectionObserver)
        }
    }

    var currentSource: InputSourceItem? {
        inputSources.first { $0.id == currentSourceID }
    }

    func refresh() {
        currentSourceID = Self.currentKeyboardInputSourceID()
        inputSources = Self.loadEnabledKeyboardInputSources()
        registerHotkeysIfNeeded()
    }

    func isCurrent(_ source: InputSourceItem) -> Bool {
        source.id == currentSourceID
    }

    func shortcutName(for sourceID: String) -> KeyboardShortcuts.Name {
        .init("inputSource.\(sourceID)")
    }

    func handleShortcutChange(for sourceID: String, shortcut: KeyboardShortcuts.Shortcut?) {
        statusMessage = nil

        guard let shortcut else {
            return
        }

        for source in inputSources where source.id != sourceID {
            let name = shortcutName(for: source.id)

            guard KeyboardShortcuts.getShortcut(for: name) == shortcut else {
                continue
            }

            KeyboardShortcuts.setShortcut(nil, for: name)
        }
    }

    func selectInputSource(id: String) {
        guard let source = Self.inputSource(withID: id) else {
            statusMessage = "The selected input source is no longer available."
            refresh()
            return
        }

        let status = TISSelectInputSource(source)

        guard status == noErr else {
            statusMessage = "Switching failed with OSStatus \(status)."
            refresh()
            return
        }

        statusMessage = nil
        refresh()
    }

    private func registerHotkeysIfNeeded() {
        for source in inputSources {
            guard registeredSourceIDs.insert(source.id).inserted else {
                continue
            }

            let sourceID = source.id
            KeyboardShortcuts.onKeyUp(for: shortcutName(for: sourceID)) { [weak self] in
                Task { @MainActor [weak self] in
                    self?.selectInputSource(id: sourceID)
                }
            }
        }
    }

    private func observeSelectionChanges() {
        selectionObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(rawValue: kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.currentSourceID = Self.currentKeyboardInputSourceID()
            }
        }
    }

    private static func loadEnabledKeyboardInputSources() -> [InputSourceItem] {
        let filter = [
            kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource,
        ] as CFDictionary

        let sourceList = TISCreateInputSourceList(filter, false).takeRetainedValue() as NSArray
        var seenIDs = Set<String>()
        var items: [InputSourceItem] = []

        for item in sourceList {
            let source = item as! TISInputSource

            guard
                booleanProperty(kTISPropertyInputSourceIsEnabled, from: source),
                booleanProperty(kTISPropertyInputSourceIsSelectCapable, from: source),
                let id = stringProperty(kTISPropertyInputSourceID, from: source),
                let localizedName = stringProperty(kTISPropertyLocalizedName, from: source),
                seenIDs.insert(id).inserted
            else {
                continue
            }

            let languages = arrayProperty(kTISPropertyInputSourceLanguages, from: source)
            items.append(InputSourceItem(id: id, localizedName: localizedName, languages: languages))
        }

        return items.sorted {
            $0.localizedName.localizedStandardCompare($1.localizedName) == .orderedAscending
        }
    }

    private static func currentKeyboardInputSourceID() -> String? {
        let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        return stringProperty(kTISPropertyInputSourceID, from: source)
    }

    private static func inputSource(withID id: String) -> TISInputSource? {
        let filter = [
            kTISPropertyInputSourceID as String: id,
        ] as CFDictionary

        let sourceList = TISCreateInputSourceList(filter, false).takeRetainedValue() as NSArray
        guard let firstObject = sourceList.firstObject else {
            return nil
        }

        return firstObject as! TISInputSource
    }

    private static func stringProperty(_ key: CFString, from source: TISInputSource) -> String? {
        guard let value = TISGetInputSourceProperty(source, key) else {
            return nil
        }

        return Unmanaged<CFString>.fromOpaque(value).takeUnretainedValue() as String
    }

    private static func booleanProperty(_ key: CFString, from source: TISInputSource) -> Bool {
        guard let value = TISGetInputSourceProperty(source, key) else {
            return false
        }

        let cfValue = Unmanaged<CFBoolean>.fromOpaque(value).takeUnretainedValue()
        return CFBooleanGetValue(cfValue)
    }

    private static func arrayProperty(_ key: CFString, from source: TISInputSource) -> [String] {
        guard let value = TISGetInputSourceProperty(source, key) else {
            return []
        }

        return (Unmanaged<CFArray>.fromOpaque(value).takeUnretainedValue() as? [String]) ?? []
    }
}
