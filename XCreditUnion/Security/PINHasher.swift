/// X Credit Union — salted PIN hashing.
/// Why hash: a stolen Keychain dump of a 6-digit PIN in plaintext is enough to unlock the app.
import CryptoKit
import Foundation
import Security

enum PINHasher {
    /// Creates a random 16-byte salt.
    static func makeSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        // Fallback is still mixed into SHA256; do not store an empty salt.
        if status != errSecSuccess {
            bytes = Array(UUID().uuidString.utf8.prefix(16))
        }
        return Data(bytes)
    }

    /// Returns `salt` (16 bytes) + SHA256(salt || utf8(pin)) for Keychain storage.
    static func hash(pin: String, salt: Data) -> Data {
        var combined = salt
        combined.append(Data(pin.utf8))
        let digest = SHA256.hash(data: combined)
        var out = salt
        out.append(Data(digest))
        return out
    }

    /// Constant-time compare of a typed PIN against a stored blob.
    static func verify(pin: String, stored: Data) -> Bool {
        guard stored.count == 48 else { return false }
        let salt = stored.prefix(16)
        let expected = hash(pin: pin, salt: Data(salt))
        return secureEqual(expected, stored)
    }

    /// Avoids early-exit compare that could leak PIN length/timing.
    private static func secureEqual(_ a: Data, _ b: Data) -> Bool {
        guard a.count == b.count else { return false }
        var result: UInt8 = 0
        for (x, y) in zip(a, b) {
            result |= x ^ y
        }
        return result == 0
    }
}
