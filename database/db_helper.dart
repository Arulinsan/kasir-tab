// lib/database/db_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  DBHelper._internal();
  static final DBHelper instance = DBHelper._internal();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'kasir_sembako.db');
    return await openDatabase(path, version: 2,
        onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createAllTables(db);
    await _seedProducts(db);
  }

  // Migrasi dari versi lama ke versi baru
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Hapus tabel lama dan buat ulang dengan schema baru
      await db.execute('DROP TABLE IF EXISTS products');
      await _createAllTables(db);
      await _seedProducts(db);
    }
  }

  Future<void> _createAllTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        buy_price INTEGER NOT NULL DEFAULT 0,
        sell_price INTEGER NOT NULL DEFAULT 0,
        stock INTEGER NOT NULL DEFAULT 0,
        min_stock INTEGER NOT NULL DEFAULT 10,
        emoji TEXT NOT NULL DEFAULT '📦',
        unit TEXT NOT NULL DEFAULT 'PCS',
        group_name TEXT NOT NULL DEFAULT 'Lainnya',
        barcode TEXT,
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id TEXT PRIMARY KEY,
        invoice_no TEXT NOT NULL,
        cashier TEXT NOT NULL,
        sub_total INTEGER NOT NULL,
        discount_percent REAL NOT NULL,
        discount_amount INTEGER NOT NULL,
        tax_percent REAL NOT NULL,
        tax_amount INTEGER NOT NULL,
        adjustment INTEGER NOT NULL DEFAULT 0,
        grand_total INTEGER NOT NULL,
        pay_method TEXT NOT NULL,
        amount_paid INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaction_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        total INTEGER NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_flows (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        description TEXT NOT NULL,
        amount INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedProducts(Database db) async {
    final now = DateTime.now().toIso8601String();
    final products = [
      // ── Bahan Pokok ──
      {'id':'p01','name':'Beras Premium Pandan Wangi 5kg','buy_price':65000,'sell_price':72000,'stock':80,'min_stock':20,'emoji':'🌾','unit':'SAK','group_name':'Bahan Pokok'},
      {'id':'p02','name':'Beras Medium 5kg','buy_price':52000,'sell_price':58000,'stock':100,'min_stock':20,'emoji':'🌾','unit':'SAK','group_name':'Bahan Pokok'},
      {'id':'p03','name':'Gula Pasir 1kg','buy_price':12500,'sell_price':14500,'stock':200,'min_stock':30,'emoji':'🍬','unit':'KG','group_name':'Bahan Pokok'},
      {'id':'p04','name':'Gula Merah 250gr','buy_price':6000,'sell_price':7500,'stock':150,'min_stock':20,'emoji':'🍯','unit':'PCS','group_name':'Bahan Pokok'},
      {'id':'p05','name':'Minyak Goreng Filma 1L','buy_price':14500,'sell_price':17000,'stock':120,'min_stock':24,'emoji':'🫙','unit':'BTL','group_name':'Bahan Pokok'},
      {'id':'p06','name':'Minyak Goreng Sania 2L','buy_price':29000,'sell_price':33000,'stock':88,'min_stock':12,'emoji':'🛢️','unit':'BTL','group_name':'Bahan Pokok'},
      {'id':'p07','name':'Tepung Terigu Segitiga Biru 1kg','buy_price':10500,'sell_price':12500,'stock':90,'min_stock':20,'emoji':'🌾','unit':'KG','group_name':'Bahan Pokok'},
      {'id':'p08','name':'Garam Dapur Revina 250gr','buy_price':2200,'sell_price':3000,'stock':200,'min_stock':30,'emoji':'🧂','unit':'PCS','group_name':'Bahan Pokok'},

      // ── Makanan ──
      {'id':'p09','name':'Indomie Goreng','buy_price':2800,'sell_price':3500,'stock':500,'min_stock':100,'emoji':'🍜','unit':'PCS','group_name':'Makanan'},
      {'id':'p10','name':'Indomie Soto Ayam','buy_price':2800,'sell_price':3500,'stock':400,'min_stock':100,'emoji':'🍜','unit':'PCS','group_name':'Makanan'},
      {'id':'p11','name':'Indomie Dus (40 pcs)','buy_price':105000,'sell_price':120000,'stock':15,'min_stock':5,'emoji':'📦','unit':'DUS','group_name':'Makanan'},
      {'id':'p12','name':'Mie Sedaap Goreng','buy_price':2600,'sell_price':3200,'stock':350,'min_stock':80,'emoji':'🍜','unit':'PCS','group_name':'Makanan'},
      {'id':'p13','name':'Biscuit Oreo Original','buy_price':8500,'sell_price':10000,'stock':72,'min_stock':12,'emoji':'🍪','unit':'PCS','group_name':'Makanan'},
      {'id':'p14','name':'Sardines ABC 425gr','buy_price':18000,'sell_price':22000,'stock':48,'min_stock':12,'emoji':'🐟','unit':'KLG','group_name':'Makanan'},
      {'id':'p15','name':'Kecap Manis Bango 135ml','buy_price':7000,'sell_price':8500,'stock':60,'min_stock':12,'emoji':'🍶','unit':'BTL','group_name':'Makanan'},
      {'id':'p16','name':'Saos Tomat ABC 135ml','buy_price':6500,'sell_price':8000,'stock':55,'min_stock':12,'emoji':'🍅','unit':'BTL','group_name':'Makanan'},

      // ── Minuman ──
      {'id':'p17','name':'Aqua 600ml','buy_price':2500,'sell_price':3500,'stock':240,'min_stock':48,'emoji':'💧','unit':'BTL','group_name':'Minuman'},
      {'id':'p18','name':'Aqua Galon 19L','buy_price':15000,'sell_price':20000,'stock':20,'min_stock':5,'emoji':'🪣','unit':'PCS','group_name':'Minuman'},
      {'id':'p19','name':'Teh Botol Sosro 330ml','buy_price':4000,'sell_price':5000,'stock':144,'min_stock':24,'emoji':'🧋','unit':'BTL','group_name':'Minuman'},
      {'id':'p20','name':'Susu Ultra Milk Cokelat 1L','buy_price':14500,'sell_price':17500,'stock':89,'min_stock':12,'emoji':'🥛','unit':'BTL','group_name':'Minuman'},
      {'id':'p21','name':'Pocari Sweat 500ml','buy_price':6500,'sell_price':8000,'stock':72,'min_stock':12,'emoji':'🫗','unit':'BTL','group_name':'Minuman'},
      {'id':'p22','name':'Kopi Kapal Api Sachet','buy_price':1200,'sell_price':1500,'stock':300,'min_stock':60,'emoji':'☕','unit':'SCH','group_name':'Minuman'},

      // ── Snack & Camilan ──
      {'id':'p23','name':'Chitato Sapi Panggang 68gr','buy_price':9000,'sell_price':11000,'stock':60,'min_stock':12,'emoji':'🍟','unit':'PCS','group_name':'Snack & Camilan'},
      {'id':'p24','name':'Taro Net 70gr','buy_price':7500,'sell_price':9500,'stock':48,'min_stock':12,'emoji':'🥐','unit':'PCS','group_name':'Snack & Camilan'},
      {'id':'p25','name':'Permen Kopiko','buy_price':500,'sell_price':800,'stock':500,'min_stock':100,'emoji':'🍬','unit':'PCS','group_name':'Snack & Camilan'},

      // ── Rumah Tangga ──
      {'id':'p26','name':'So Klin Liquid 1.6L','buy_price':28000,'sell_price':32000,'stock':72,'min_stock':12,'emoji':'🧴','unit':'BTL','group_name':'Rumah Tangga'},
      {'id':'p27','name':'Rinso Anti Noda 800gr','buy_price':22000,'sell_price':27000,'stock':60,'min_stock':12,'emoji':'🧺','unit':'PAK','group_name':'Rumah Tangga'},
      {'id':'p28','name':'Sunlight Lemon 400ml','buy_price':8000,'sell_price':10000,'stock':80,'min_stock':12,'emoji':'🍋','unit':'BTL','group_name':'Rumah Tangga'},
      {'id':'p29','name':'Super Sol Karbol 800ml','buy_price':15000,'sell_price':18400,'stock':43,'min_stock':10,'emoji':'🧹','unit':'BTL','group_name':'Rumah Tangga'},

      // ── Kebersihan ──
      {'id':'p30','name':'Tissue Paseo 250s 3ply','buy_price':7500,'sell_price':9000,'stock':65,'min_stock':12,'emoji':'🧻','unit':'PAK','group_name':'Kebersihan'},
      {'id':'p31','name':'Tissue Basah Dettol 10s','buy_price':7500,'sell_price':9300,'stock':200,'min_stock':24,'emoji':'🧻','unit':'PCS','group_name':'Kebersihan'},
      {'id':'p32','name':'Sabun Lifebuoy 80gr','buy_price':4500,'sell_price':5500,'stock':100,'min_stock':20,'emoji':'🧼','unit':'PCS','group_name':'Kebersihan'},

      // ── Obat & Kesehatan ──
      {'id':'p33','name':'Tolak Angin Cair 15ml','buy_price':2800,'sell_price':3500,'stock':150,'min_stock':24,'emoji':'💊','unit':'SCH','group_name':'Obat & Kesehatan'},
      {'id':'p34','name':'Paramex Sakit Kepala','buy_price':2500,'sell_price':3500,'stock':100,'min_stock':20,'emoji':'💊','unit':'PCS','group_name':'Obat & Kesehatan'},
      {'id':'p35','name':'Betadine Antiseptik 60ml','buy_price':18000,'sell_price':23000,'stock':30,'min_stock':6,'emoji':'🩺','unit':'BTL','group_name':'Obat & Kesehatan'},

      // ── Rokok ──
      {'id':'p36','name':'Gudang Garam Surya 16 Batang','buy_price':22000,'sell_price':25000,'stock':100,'min_stock':20,'emoji':'🚬','unit':'BKS','group_name':'Rokok'},
      {'id':'p37','name':'Sampoerna Mild 16 Batang','buy_price':26000,'sell_price':29000,'stock':80,'min_stock':20,'emoji':'🚬','unit':'BKS','group_name':'Rokok'},
    ];

    final batch = db.batch();
    for (final p in products) {
      batch.insert('products', {...p, 'created_at': now});
    }
    await batch.commit(noResult: true);
  }

  Future<void> resetDatabase() async {
    final dbPath = await getDatabasesPath();
    await deleteDatabase(join(dbPath, 'kasir_sembako.db'));
    _db = null;
    await database;
  }
}
