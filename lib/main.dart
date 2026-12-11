import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'app_state.dart';
import 'models.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NPosApp());
}

class NPosApp extends StatelessWidget {
  const NPosApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState();
    return FutureBuilder<void>(
      future: state.init(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return AnimatedBuilder(
          animation: state,
          builder: (context, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'N-POS',
            theme: _theme(Brightness.light),
            darkTheme: _theme(Brightness.dark),
            themeMode: ThemeMode.light,
            home: PinScreen(state: state),
          ),
        );
      },
    );
  }
}

ThemeData _theme(Brightness brightness) {
  const primary = Color(0xFF4F46E5);
  const pay = Color(0xFF10B981);
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: brightness,
    primary: primary,
    surface: isDark ? const Color(0xFF17181C) : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: isDark ? const Color(0xFF111218) : const Color(0xFFF4F5FB),
    textTheme: ThemeData(brightness: brightness).textTheme.apply(
          fontFamily: 'sans-serif',
          bodyColor: isDark ? Colors.white : const Color(0xFF1E1B4B),
          displayColor: isDark ? Colors.white : const Color(0xFF1E1B4B),
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: pay,
        foregroundColor: const Color(0xFF022C22),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF25262D) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
    ),
  );
}

final rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.state});
  final AppState state;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String pin = '';
  int wrongAttempts = 0;
  DateTime? lockedUntil;

  void press(String value) {
    if (lockedUntil != null && DateTime.now().isBefore(lockedUntil!)) return;
    if (value == 'hapus') {
      if (pin.isNotEmpty) setState(() => pin = pin.substring(0, pin.length - 1));
    } else if (value == 'masuk') {
      if (pin == '12345') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MainShell(state: widget.state)),
        );
      } else {
        setState(() {
          wrongAttempts++;
          pin = '';
          if (wrongAttempts >= 5) lockedUntil = DateTime.now().add(const Duration(seconds: 30));
        });
      }
    } else if (pin.length < 5) {
      setState(() => pin += value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = lockedUntil != null && DateTime.now().isBefore(lockedUntil!);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Card(
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('N-POS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4F46E5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('Pemilik', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: const Text('Kasir 1'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(locked ? 'Terkunci 30 detik' : 'Masukkan PIN',
                      style: TextStyle(color: locked ? const Color(0xFFF59E0B) : null)),
                  const SizedBox(height: 12),
                  Text('•' * pin.length, style: const TextStyle(fontSize: 22, letterSpacing: 8)),
                  const SizedBox(height: 12),
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: row.map((v) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: OutlinedButton(onPressed: () => press(v), child: Text(v)),
                          ),
                        )).toList(),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(child: OutlinedButton(onPressed: () => press('hapus'), child: const Text('Hapus'))),
                      const SizedBox(width: 8),
                      Expanded(child: OutlinedButton(onPressed: () => press('0'), child: const Text('0'))),
                      const SizedBox(width: 8),
                      Expanded(child: FilledButton(onPressed: () => press('masuk'), child: const Text('Masuk'))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.state});
  final AppState state;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final screens = [
      CashierScreen(state: widget.state),
      ProductsScreen(state: widget.state),
      ReportScreen(state: widget.state),
      BackupScreen(state: widget.state),
    ];
    if (width < 600) {
      return Scaffold(
        body: screens[index],
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Kasir'),
            NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Produk'),
            NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
            NavigationDestination(icon: Icon(Icons.backup), label: 'Lainnya'),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 168,
            color: const Color(0xFF1E1B4B),
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                const Text('N-POS', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 24),
                _NavItem(label: 'Kasir', icon: Icons.point_of_sale, active: index == 0, onTap: () => setState(() => index = 0)),
                _NavItem(label: 'Produk & stok', icon: Icons.inventory_2, active: index == 1, onTap: () => setState(() => index = 1)),
                _NavItem(label: 'Laporan', icon: Icons.bar_chart, active: index == 2, onTap: () => setState(() => index = 2)),
                _NavItem(label: 'Cadangan', icon: Icons.backup, active: index == 3, onTap: () => setState(() => index = 3)),
              ],
            ),
          ),
          Expanded(child: screens[index]),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.label, required this.icon, required this.active, required this.onTap});
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF4F46E5) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: const TextStyle(color: Colors.white))),
            ],
          ),
        ),
      ),
    );
  }
}

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key, required this.state});
  final AppState state;

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  String category = 'Semua';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final products = widget.state.products.where((p) {
      final categoryMatch = category == 'Semua' || p.category == category;
      final queryMatch = query.isEmpty ||
          p.name.toLowerCase().contains(query.toLowerCase()) ||
          p.id.toLowerCase().contains(query.toLowerCase());
      return categoryMatch && queryMatch;
    }).toList();

    final catalog = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            key: const Key('SearchBar'),
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari / scan barang',
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: ['Semua', 'Sembako', 'Minuman', 'Lainnya'].map((c) =>
              ChoiceChip(
                key: Key('Category_$c'),
                label: Text(c),
                selected: category == c,
                onSelected: (_) => setState(() => category = c),
              ),
            ).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: width < 600 ? 2 : (width < 1200 ? 3 : 4),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: width < 600 ? 0.95 : 1.05,
            ),
            itemCount: products.length,
            itemBuilder: (context, i) {
              final p = products[i];
              return InkWell(
                key: Key('Product_${p.id}'),
                onTap: () => widget.state.addToCart(p),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: [
                              const Color(0xFFE0E7FF),
                              const Color(0xFFFFEDD5),
                              const Color(0xFFFEF9C3),
                              const Color(0xFFF3E8FF),
                            ][i % 4],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(rupiah.format(p.price), style: const TextStyle(color: Color(0xFF4B5563))),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    final cart = _CartPanel(state: widget.state);
    if (width < 600) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('N-POS', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Tersambung', style: TextStyle(color: Color(0xFF065F46))),
            ),
          ],
        ),
        body: catalog,
        bottomSheet: widget.state.cart.isEmpty
            ? null
            : Container(
                margin: const EdgeInsets.all(12),
                child: FilledButton(
                  key: const Key('CartBar'),
                  onPressed: () => _openCartSheet(context),
                  child: Text('${widget.state.itemCount} barang, ${rupiah.format(widget.state.total)}. Bayar'),
                ),
              ),
      );
    }

    return KeyboardListener(
      autofocus: true,
      focusNode: FocusNode(),
      onKeyEvent: (event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f9) {
          if (widget.state.cart.isNotEmpty) _openPayment(context);
        }
      },
      child: Scaffold(
        body: Row(
          children: [
            Expanded(child: catalog),
            Container(
              width: 300,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(left: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: cart,
            ),
          ],
        ),
      ),
    );
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.75,
        child: _CartPanel(state: widget.state),
      ),
    );
  }

  void _openPayment(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PaymentScreen(state: widget.state)),
    );
  }
}

class _CartPanel extends StatelessWidget {
  const _CartPanel({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text('Nota ${state.devicePrefix}-0042',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: state.cart.isEmpty
                ? const Center(child: Text('Nota masih kosong'))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: state.cart.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, i) {
                      final item = state.cart[i];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.product.name),
                                Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => state.changeQty(item, -1),
                                      icon: const Icon(Icons.remove_circle_outline),
                                    ),
                                    Text('${item.qty}'),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => state.changeQty(item, 1),
                                      icon: const Icon(Icons.add_circle_outline),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Text(rupiah.format(item.product.price * item.qty)),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE5E7EB)))),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(rupiah.format(state.total),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('PayButton'),
                    onPressed: state.cart.isEmpty
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => PaymentScreen(state: state))),
                    child: const Text('Bayar (F9)'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.state});
  final AppState state;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String method = 'Tunai';
  int received = 0;

  @override
  Widget build(BuildContext context) {
    final change = received - widget.state.total;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in widget.state.cart)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${item.product.name} × ${item.qty}'),
                          Text(rupiah.format(item.product.price * item.qty)),
                        ],
                      ),
                    ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      Text(rupiah.format(widget.state.total),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 320,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Tunai', 'QRIS', 'Kartu', 'Transfer'].map((m) =>
                    ChoiceChip(
                      label: Text(m),
                      selected: method == m,
                      onSelected: (_) => setState(() => method = m),
                    ),
                  ).toList(),
                ),
                const SizedBox(height: 16),
                const Text('Uang diterima'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [10000, 20000, 50000, 100000].map((v) =>
                    OutlinedButton(
                      onPressed: () => setState(() => received = v),
                      child: Text(rupiah.format(v)),
                    ),
                  ).toList(),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('AmountReceived'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => received = int.tryParse(v) ?? 0),
                  decoration: const InputDecoration(hintText: 'Jumlah diterima'),
                ),
                const SizedBox(height: 16),
                if (method == 'Tunai')
                  Text(received >= widget.state.total
                      ? 'Kembalian ${rupiah.format(change)}'
                      : 'Belum cukup'),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('CompleteSale'),
                    onPressed: () async {
                      final ok = await widget.state.completeSale(
                        method == 'Tunai' ? received : widget.state.total,
                      );
                      if (!mounted) return;
                      if (ok) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Transaksi berhasil disimpan')),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pembayaran belum cukup')),
                        );
                      }
                    },
                    child: const Text('Selesaikan transaksi'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Kembali'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Produk dan stok',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _showAddProduct(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah produk'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                margin: EdgeInsets.zero,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Row(children: [
                      Expanded(flex: 3, child: Text('Produk', style: TextStyle(fontWeight: FontWeight.w800))),
                      Expanded(flex: 2, child: Text('Satuan', style: TextStyle(fontWeight: FontWeight.w800))),
                      Expanded(flex: 2, child: Text('Harga jual', style: TextStyle(fontWeight: FontWeight.w800))),
                      Expanded(child: Text('Stok', style: TextStyle(fontWeight: FontWeight.w800))),
                      Expanded(child: Text('Status', style: TextStyle(fontWeight: FontWeight.w800))),
                    ]),
                    const Divider(),
                    for (final p in state.products)
                      InkWell(
                        onLongPress: () => _showStockActions(context, p),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Expanded(flex: 3, child: Text(p.name)),
                              Expanded(flex: 2, child: Text(p.baseUnit)),
                              Expanded(flex: 2, child: Text(rupiah.format(p.price))),
                              Expanded(child: Text('${p.stock}')),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: p.stock <= p.minStock
                                        ? const Color(0xFFFFF3BF)
                                        : const Color(0xFFD1FAE5),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(p.stock <= p.minStock ? 'Menipis' : 'Aman',
                                      textAlign: TextAlign.center),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStockActions(BuildContext context, Product p) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _showStockDialog(context, p, false);
              },
              child: const Text('Stok masuk'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                _showStockDialog(context, p, true);
              },
              child: const Text('Stok opname'),
            ),
          ],
        ),
      ),
    );
  }

  void _showStockDialog(BuildContext context, Product p, bool opname) {
    final controller = TextEditingController(text: opname ? '${p.stock}' : '');
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(opname ? 'Stok opname' : 'Stok masuk'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Jumlah'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final qty = int.tryParse(controller.text) ?? 0;
              if (qty >= 0) opname ? state.stockOpname(p, qty) : state.stockIn(p, qty);
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAddProduct(BuildContext context) {
    final name = TextEditingController();
    final cost = TextEditingController();
    final price = TextEditingController();
    final stock = TextEditingController(text: '0');
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah produk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 8),
            TextField(controller: cost, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Modal')),
            const SizedBox(height: 8),
            TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga jual')),
            const SizedBox(height: 8),
            TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok awal')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              state.addProduct(Product(
                id: const Uuid().v4(),
                name: name.text.trim(),
                category: 'Lainnya',
                baseUnit: 'pcs',
                cost: int.tryParse(cost.text) ?? 0,
                price: int.tryParse(price.text) ?? 0,
                stock: int.tryParse(stock.text) ?? 0,
                minStock: 5,
              ));
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            const Text('Laporan hari ini',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = [
                  _SummaryCard(title: 'Omzet', value: rupiah.format(state.todaySales)),
                  _SummaryCard(title: 'Laba kotor', value: rupiah.format(state.todayGrossProfit)),
                  _SummaryCard(title: 'Jumlah nota', value: '${state.todayReceiptCount}'),
                ];
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: cards.map((c) => SizedBox(
                    width: constraints.maxWidth < 700 ? constraints.maxWidth : 260,
                    child: c,
                  )).toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Nota hari ini', style: TextStyle(fontWeight: FontWeight.w800)),
                    const Divider(),
                    if (state.sales.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Belum ada transaksi'),
                      )
                    else
                      for (final sale in state.sales.reversed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(child: Text(sale.number)),
                              Text(sale.voided ? 'Dibatalkan' : rupiah.format(sale.total)),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key, required this.state});
  final AppState state;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String message = 'Belum ada cadangan';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            const Text('Struk dan cadangan',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cadangan data',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(message),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 280,
                      child: FilledButton(
                        onPressed: () async {
                          await widget.state.backup();
                          setState(() => message = 'Cadangan terenkripsi dibuat');
                        },
                        child: const Text('Cadangkan sekarang'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 280,
                      child: OutlinedButton(
                        onPressed: () async {
                          final ok = await widget.state.restore();
                          setState(() => message =
                              ok ? 'Cadangan berhasil dipulihkan' : 'Pemulihan gagal');
                        },
                        child: const Text('Pulihkan dari file'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
