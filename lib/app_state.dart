import 'dart:convert';
import 'dart:io';

import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';

class AppState extends ChangeNotifier {
  AppState();

  final _uuid = const Uuid();
  Database? _db;
  final List<Product> products = [];
  final List<CartItem> cart = [];
  final List<SaleRecord> sales = [];
  String devicePrefix = 'D1';
  int _saleSequence = 42;
  bool initialized = false;

  Future<void> init() async {
    if (initialized) return;
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    _db = sqlite3.open('${dir.path}/npos.db');
    _createTables();
    await _load();
    initialized = true;
    notifyListeners();
  }

  void _createTables() {
    _db!.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY, name TEXT, category TEXT, base_unit TEXT,
        cost INTEGER, price INTEGER, stock INTEGER, min_stock INTEGER
      );
      CREATE TABLE IF NOT EXISTS sales (
        id TEXT PRIMARY KEY, number TEXT, subtotal INTEGER, discount INTEGER,
        tax INTEGER, total INTEGER, cost INTEGER, created_at TEXT, voided INTEGER DEFAULT 0
      );
      CREATE TABLE IF NOT EXISTS sale_items (
        id TEXT PRIMARY KEY, sale_id TEXT, product_id TEXT, name TEXT,
        qty INTEGER, factor INTEGER, price INTEGER, cost INTEGER
      );
      CREATE TABLE IF NOT EXISTS stock_movements (
        id TEXT PRIMARY KEY, product_id TEXT, qty INTEGER, type TEXT,
        source_id TEXT, created_at TEXT
      );
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY, value TEXT
      );
    ''');
  }

  Future<void> _load() async {
    final rows = _db!.select('SELECT * FROM products');
    for (final row in rows) {
      products.add(Product(
        id: row['id'] as String,
        name: row['name'] as String,
        category: row['category'] as String,
        baseUnit: row['base_unit'] as String,
        cost: row['cost'] as int,
        price: row['price'] as int,
        stock: row['stock'] as int,
        minStock: row['min_stock'] as int,
      ));
    }
    if (products.isEmpty) _seed();

    final saleRows = _db!.select('SELECT * FROM sales ORDER BY created_at');
    for (final row in saleRows) {
      final itemRows = _db!.select(
        'SELECT * FROM sale_items WHERE sale_id = ?',
        [row['id']],
      );
      final items = itemRows.map((item) {
        final product = products.firstWhere(
          (p) => p.id == item['product_id'],
          orElse: () => Product(
            id: item['product_id'] as String,
            name: item['name'] as String,
            category: '',
            baseUnit: 'pcs',
            cost: item['cost'] as int,
            price: item['price'] as int,
            stock: 0,
            minStock: 0,
          ),
        );
        return CartItem(product: product, qty: item['qty'] as int);
      }).toList();
      final sale = SaleRecord(
        id: row['id'] as String,
        number: row['number'] as String,
        subtotal: row['subtotal'] as int,
        tax: row['tax'] as int,
        total: row['total'] as int,
        cost: row['cost'] as int,
        createdAt: DateTime.parse(row['created_at'] as String),
        items: items,
      );
      if (row['voided'] == 1) sale.voided = true;
      sales.add(sale);
    }
  }

  void _seed() {
    final seed = [
      ['beras', 'Beras 5 kg', 'Sembako', 'karung', 60000, 76000, 12, 3],
      ['indomie', 'Indomie Goreng', 'Sembako', 'pcs', 2500, 3500, 6, 10],
      ['minyak', 'Minyak Goreng 1 L', 'Sembako', 'pcs', 15000, 19000, 24, 5],
      ['gula', 'Gula 1 kg', 'Sembako', 'pcs', 15000, 18000, 18, 5],
      ['air', 'Air Mineral 600 ml', 'Minuman', 'pcs', 3000, 4000, 30, 8],
      ['susu', 'Susu UHT 1 L', 'Minuman', 'pcs', 17000, 20000, 20, 4],
      ['sabun', 'Sabun Mandi', 'Lainnya', 'pcs', 3500, 5000, 16, 5],
      ['telur', 'Telur 1 kg', 'Sembako', 'pcs', 25000, 29000, 10, 3],
    ];
    for (final r in seed) {
      final p = Product(
        id: r[0] as String,
        name: r[1] as String,
        category: r[2] as String,
        baseUnit: r[3] as String,
        cost: r[4] as int,
        price: r[5] as int,
        stock: r[6] as int,
        minStock: r[7] as int,
      );
      products.add(p);
      _db!.execute(
        'INSERT OR REPLACE INTO products VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [p.id, p.name, p.category, p.baseUnit, p.cost, p.price, p.stock, p.minStock],
      );
    }
  }

  int get subtotal => cart.fold(0, (sum, item) => sum + item.product.price * item.qty);
  int get tax => 0;
  int get total => subtotal;
  int get itemCount => cart.fold(0, (sum, item) => sum + item.qty);

  void addToCart(Product product) {
    final index = cart.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      cart[index].qty++;
    } else {
      cart.add(CartItem(product: product));
    }
    notifyListeners();
  }

  void changeQty(CartItem item, int delta) {
    item.qty += delta;
    if (item.qty <= 0) cart.remove(item);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  Future<bool> completeSale(int received) async {
    if (cart.isEmpty || received < total) return false;
    final id = _uuid.v4();
    _saleSequence++;
    final number = '$devicePrefix-${_saleSequence.toString().padLeft(4, '0')}';
    final cost = cart.fold<int>(0, (sum, item) => sum + item.product.cost * item.qty);
    final sale = SaleRecord(
      id: id,
      number: number,
      subtotal: subtotal,
      tax: tax,
      total: total,
      cost: cost,
      createdAt: DateTime.now().toUtc(),
      items: cart.map((i) => CartItem(product: i.product, qty: i.qty)).toList(),
    );
    sales.add(sale);
    _db!.execute(
      'INSERT INTO sales VALUES (?, ?, ?, 0, ?, ?, ?, ?, 0)',
      [id, number, subtotal, tax, total, cost, sale.createdAt.toIso8601String()],
    );
    for (final item in cart) {
      final movementId = _uuid.v4();
      item.product.stock -= item.qty;
      _db!.execute(
        'UPDATE products SET stock = ? WHERE id = ?',
        [item.product.stock, item.product.id],
      );
      _db!.execute(
        'INSERT INTO stock_movements VALUES (?, ?, ?, ?, ?, ?)',
        [movementId, item.product.id, -item.qty, 'sale', id,
         sale.createdAt.toIso8601String()],
      );
      _db!.execute(
        'INSERT INTO sale_items VALUES (?, ?, ?, ?, ?, 1, ?, ?)',
        [_uuid.v4(), id, item.product.id, item.product.name, item.qty,
         item.product.price, item.product.cost],
      );
    }
    clearCart();
    notifyListeners();
    return true;
  }

  void addProduct(Product product) {
    products.add(product);
    _db!.execute(
      'INSERT OR REPLACE INTO products VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [product.id, product.name, product.category, product.baseUnit,
       product.cost, product.price, product.stock, product.minStock],
    );
    notifyListeners();
  }

  void stockIn(Product product, int qty) {
    product.stock += qty;
    _db!.execute('UPDATE products SET stock = ? WHERE id = ?',
        [product.stock, product.id]);
    _db!.execute(
      'INSERT INTO stock_movements VALUES (?, ?, ?, ?, ?, ?)',
      [_uuid.v4(), product.id, qty, 'in', '', DateTime.now().toUtc().toIso8601String()],
    );
    notifyListeners();
  }

  void stockOpname(Product product, int actual) {
    final delta = actual - product.stock;
    product.stock = actual;
    _db!.execute('UPDATE products SET stock = ? WHERE id = ?',
        [actual, product.id]);
    _db!.execute(
      'INSERT INTO stock_movements VALUES (?, ?, ?, ?, ?, ?)',
      [_uuid.v4(), product.id, delta, 'opname', '', DateTime.now().toUtc().toIso8601String()],
    );
    notifyListeners();
  }

  int get todaySales => sales
      .where((s) => !s.voided &&
          s.createdAt.year == DateTime.now().toUtc().year &&
          s.createdAt.month == DateTime.now().toUtc().month &&
          s.createdAt.day == DateTime.now().toUtc().day)
      .fold(0, (sum, s) => sum + s.total);

  int get todayGrossProfit => sales
      .where((s) => !s.voided &&
          s.createdAt.year == DateTime.now().toUtc().year &&
          s.createdAt.month == DateTime.now().toUtc().month &&
          s.createdAt.day == DateTime.now().toUtc().day)
      .fold(0, (sum, s) => sum + s.total - s.cost);

  int get todayReceiptCount => sales
      .where((s) => !s.voided &&
          s.createdAt.year == DateTime.now().toUtc().year &&
          s.createdAt.month == DateTime.now().toUtc().month &&
          s.createdAt.day == DateTime.now().toUtc().day)
      .length;

  Future<void> backup() async {
    final prefs = await SharedPreferences.getInstance();
    final keyText = prefs.getString('backup_key') ?? _uuid.v4();
    await prefs.setString('backup_key', keyText);
    final key = encrypt.Key.fromUtf8(keyText.padRight(32, 'x').substring(0, 32));
    final iv = encrypt.IV.fromLength(16);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final payload = jsonEncode({
      'products': products.map((p) => {
            'id': p.id,
            'name': p.name,
            'category': p.category,
            'baseUnit': p.baseUnit,
            'cost': p.cost,
            'price': p.price,
            'stock': p.stock,
            'minStock': p.minStock,
          }).toList(),
      'sales': sales.map((s) => {
            'id': s.id,
            'number': s.number,
            'total': s.total,
            'subtotal': s.subtotal,
            'tax': s.tax,
            'cost': s.cost,
            'createdAt': s.createdAt.toIso8601String(),
            'voided': s.voided,
          }).toList(),
    });
    final encrypted = encrypter.encrypt(payload, iv: iv);
    final saveUri = await FilePicker.saveFile(
      dialogTitle: 'Simpan cadangan terenkripsi',
      fileName: 'npos-backup-${DateTime.now().toIso8601String().substring(0, 10)}.npos',
      bytes: Uint8List.fromList('${iv.base64}:${encrypted.base64}'.codeUnits),
    );
    if (saveUri != null) await File(saveUri.toFilePath()).writeAsBytes(
      Uint8List.fromList('${iv.base64}:${encrypted.base64}'.codeUnits),
    );
  }

  Future<bool> restore() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['npos'],
    );
    if (result == null) return false;
    final bytes = await result.readAsBytes();
    final prefs = await SharedPreferences.getInstance();
    final keyText = prefs.getString('backup_key');
    if (keyText == null) return false;
    try {
      final data = utf8.decode(bytes);
      final parts = data.split(':');
      final key = encrypt.Key.fromUtf8(keyText.padRight(32, 'x').substring(0, 32));
      final encrypter = encrypt.Encrypter(encrypt.AES(key));
      final decrypted = encrypter.decrypt(
        encrypt.Encrypted.fromBase64(parts[1]),
        iv: encrypt.IV.fromBase64(parts[0]),
      );
      final payload = jsonDecode(decrypted) as Map<String, dynamic>;
      products.clear();
      for (final r in payload['products'] as List) {
        final m = r as Map<String, dynamic>;
        final p = Product(
          id: m['id'] as String,
          name: m['name'] as String,
          category: m['category'] as String,
          baseUnit: m['baseUnit'] as String,
          cost: m['cost'] as int,
          price: m['price'] as int,
          stock: m['stock'] as int,
          minStock: m['minStock'] as int,
        );
        products.add(p);
        _db!.execute(
          'INSERT OR REPLACE INTO products VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [p.id, p.name, p.category, p.baseUnit, p.cost, p.price, p.stock, p.minStock],
        );
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void disposeDb() {
    _db?.close();
  }
}
