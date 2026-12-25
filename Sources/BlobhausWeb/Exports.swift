import BlobhausCore

// What Web/game.js can call. WebAssembly passes only numbers, so text and pictures go through memory:
// the page asks where something starts and how long it is, and copies it before the next call.

private nonisolated(unsafe) var game = WebGame()

/// Text on its way into the game.
private nonisolated(unsafe) var inbox: [UInt8] = []

@_cdecl("blobhaus_inbox")
public func inbox(length: Int32) -> UnsafeMutablePointer<UInt8>? {
    inbox = Array(repeating: 0, count: Int(length))
    return inbox.withUnsafeMutableBufferPointer { $0.baseAddress }
}

/// Starts at the title, with the saved game from the inbox. Returns 0 when that game can't be read.
@_cdecl("blobhaus_start")
public func start(isTouch: Int32, seed: Double) -> Int32 {
    Buttons.current = isTouch == 1 ? .touch : .browserKeyboard
    if isTouch == 1 { Sheet.useBiggerCharacters() }
    return game.start(saved: inbox, seed: UInt64(seed)) ? 1 : 0
}

@_cdecl("blobhaus_press")
public func press(key: Int32) { game.press(Int(key)) }

@_cdecl("blobhaus_release")
public func release(key: Int32) { game.release(Int(key)) }

@_cdecl("blobhaus_release_all")
public func releaseAll() { game.controls.releaseAll() }

@_cdecl("blobhaus_point")
public func point(column: Double, row: Double) { game.controls.point(atColumn: column, row: row) }

/// From now on the revolver aims by itself.
@_cdecl("blobhaus_stop_pointing")
public func stopPointing() { game.controls.stopPointing() }

@_cdecl("blobhaus_advance")
public func advance(seconds: Double) { game.advance(by: seconds) }

/// The picture of this moment, as numbers. See PictureWriter.
@_cdecl("blobhaus_picture")
public func picture() -> UnsafePointer<UInt32>? { game.paint() }

@_cdecl("blobhaus_picture_length")
public func pictureLength() -> Int32 { Int32(game.numbers.count) }

/// What to play and which buttons to show, as JSON.
@_cdecl("blobhaus_news")
public func news() -> UnsafePointer<UInt8>? { game.tellNews() }

/// The saved game, as JSON.
@_cdecl("blobhaus_save")
public func save() -> UnsafePointer<UInt8>? { game.save() }

@_cdecl("blobhaus_text_length")
public func textLength() -> Int32 { Int32(game.text.count) }

/// Lets the computer play, for Web/test.js. The class is a number from 0 to 2.
@_cdecl("blobhaus_let_pilot_play")
public func letPilotPlay(heroClass: Int32) { game.letPilotPlay(as: Int(heroClass)) }
