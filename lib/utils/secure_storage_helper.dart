import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageHelper {
  static const _storage = FlutterSecureStorage();

  static const _adminPasswordKey = 'admin_password';
  // Stored format: v1$<salt-hex>$<sha256(salt + ':' + pin)-hex>
  static const _hashPrefix = 'v1\$';

  static String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  /// Whether an owner PIN has been set. There is intentionally NO default
  /// PIN: on first use the owner is asked to create one.
  static Future<bool> hasAdminPassword() async {
    final stored = await _storage.read(key: _adminPasswordKey);
    return stored != null && stored.isNotEmpty;
  }

  /// Stores the owner PIN hashed with a random salt (never plaintext).
  static Future<void> setAdminPassword(String password) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    await _storage.write(
      key: _adminPasswordKey,
      value: '$_hashPrefix$salt\$${_hash(salt, password)}',
    );
  }

  /// Verifies [password] against the stored owner PIN.
  ///
  /// Legacy installs stored the PIN in plaintext; a correct entry is
  /// transparently migrated to the salted-hash format. Returns false when
  /// no PIN has been set yet (callers should run first-run setup instead).
  static Future<bool> verifyAdminPassword(String password) async {
    final stored = await _storage.read(key: _adminPasswordKey);
    if (stored == null || stored.isEmpty) return false;
    if (stored.startsWith(_hashPrefix)) {
      final parts = stored.split('\$');
      if (parts.length != 3) return false;
      return _hash(parts[1], password) == parts[2];
    }
    // Legacy plaintext value: migrate on successful entry.
    if (password == stored) {
      await setAdminPassword(password);
      return true;
    }
    return false;
  }

  static Future<String> getSelectedPrinter() async {
    final pr = await _storage.read(key: 'selected_printer');
    return pr ?? 'Xprinter XP-T371U';
  }

  static Future<void> setSelectedPrinter(String printer) async {
    await _storage.write(key: 'selected_printer', value: printer);
  }

  // Store Settings
  static Future<void> saveStoreSettings({
    required String title,
    required String description,
    required String phone,
    String? footer,
    String? subFooter,
    String? logoPath,
    String? currencySymbol,
    String? paperSize,
    String? backupFolderPath,
  }) async {
    await _storage.write(key: 'store_title', value: title);
    await _storage.write(key: 'store_description', value: description);
    await _storage.write(key: 'store_phone', value: phone);
    await _storage.write(key: 'store_footer', value: footer ?? '');
    await _storage.write(key: 'store_sub_footer', value: subFooter ?? '');
    await _storage.write(key: 'store_logo_path', value: logoPath ?? '');
    await _storage.write(key: 'store_currency_symbol', value: currencySymbol ?? 'Rs');
    await _storage.write(key: 'store_paper_size', value: paperSize ?? '80 mm');
    await _storage.write(key: 'store_backup_folder_path', value: backupFolderPath ?? '');
  }

  static Future<Map<String, String>> getStoreSettings() async {
    return {
      'title': await _storage.read(key: 'store_title') ?? 'Wajahat POS',
      'description': await _storage.read(key: 'store_description') ?? 'Offline POS & Inventory Management System',
      'phone': await _storage.read(key: 'store_phone') ?? '',
      'footer': await _storage.read(key: 'store_footer') ?? '',
      'subFooter': await _storage.read(key: 'store_sub_footer') ?? '',
      'logoPath': await _storage.read(key: 'store_logo_path') ?? '',
      'currencySymbol': await _storage.read(key: 'store_currency_symbol') ?? 'Rs',
      'paperSize': await _storage.read(key: 'store_paper_size') ?? '80 mm',
      'backupFolderPath': await _storage.read(key: 'store_backup_folder_path') ?? '',
    };
  }
}
