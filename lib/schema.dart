/// SQLite schema for TAWFEERI. Money columns are INTEGER minor units (piasters).
/// Quantities are REAL (not money). Dates are ISO-8601 TEXT (UTC) or 'YYYY-MM-DD'.
/// Bump [kDbVersion] and append to [migrations] to evolve without losing user data.
const kDbName = 'tawfeeri.db';
const kDbVersion = 2;

const List<String> createStatements = [
  '''CREATE TABLE settings(
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )''',
  '''CREATE TABLE categories(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT NOT NULL UNIQUE,
    name_ar TEXT NOT NULL,
    name_en TEXT NOT NULL,
    kind TEXT NOT NULL CHECK(kind IN ('product','recipe','expense','store')),
    icon TEXT
  )''',
  '''CREATE TABLE household_members(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    age_group TEXT CHECK(age_group IN ('child','teen','adult','senior') OR age_group IS NULL),
    portion_factor REAL NOT NULL DEFAULT 1.0 CHECK(portion_factor > 0),
    allergies TEXT,
    created_at TEXT NOT NULL
  )''',
  '''CREATE TABLE food_preferences(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    member_id INTEGER REFERENCES household_members(id) ON DELETE CASCADE,
    type TEXT NOT NULL CHECK(type IN ('like','dislike','avoid_tag','prefer_tag','allergy')),
    value TEXT NOT NULL
  )''',
  '''CREATE TABLE budgets(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    period TEXT NOT NULL CHECK(period IN ('daily','weekly','monthly')),
    amount INTEGER NOT NULL CHECK(amount >= 0),
    start_date TEXT NOT NULL,
    end_date TEXT,
    is_active INTEGER NOT NULL DEFAULT 1
  )''',
  '''CREATE TABLE stores(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    type TEXT NOT NULL,
    address TEXT,
    area TEXT,
    phone TEXT,
    notes TEXT,
    image_path TEXT,
    delivers INTEGER NOT NULL DEFAULT 0,
    delivery_fee INTEGER CHECK(delivery_fee IS NULL OR delivery_fee >= 0),
    opening_hours TEXT,
    is_favorite INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  )''',
  '''CREATE TABLE products(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name_ar TEXT NOT NULL,
    name_en TEXT NOT NULL,
    category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
    unit TEXT NOT NULL,
    default_price INTEGER CHECK(default_price IS NULL OR default_price >= 0),
    is_seed INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    code TEXT
  )''',
  '''CREATE TABLE store_products(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    store_id INTEGER NOT NULL REFERENCES stores(id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    price INTEGER NOT NULL CHECK(price >= 0),
    unit TEXT NOT NULL,
    source TEXT NOT NULL CHECK(source IN ('manual','invoice')),
    recorded_at TEXT NOT NULL,
    UNIQUE(store_id, product_id, recorded_at)
  )''',
  '''CREATE TABLE inventory(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    category_id INTEGER REFERENCES categories(id) ON DELETE SET NULL,
    quantity REAL NOT NULL CHECK(quantity >= 0),
    unit TEXT NOT NULL,
    purchase_price INTEGER CHECK(purchase_price IS NULL OR purchase_price >= 0),
    purchase_date TEXT,
    expiry_date TEXT,
    low_threshold REAL,
    image_path TEXT,
    notes TEXT
  )''',
  '''CREATE TABLE recipes(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    code TEXT UNIQUE,
    name_ar TEXT NOT NULL,
    name_en TEXT NOT NULL,
    description_ar TEXT,
    description_en TEXT,
    category TEXT NOT NULL,
    cuisine TEXT NOT NULL CHECK(cuisine IN ('egyptian_arab','western_world')),
    prep_minutes INTEGER NOT NULL CHECK(prep_minutes >= 0),
    cook_minutes INTEGER NOT NULL CHECK(cook_minutes >= 0),
    difficulty TEXT NOT NULL CHECK(difficulty IN ('easy','medium','hard')),
    servings INTEGER NOT NULL CHECK(servings > 0),
    calories INTEGER,
    tags TEXT,
    equipment TEXT,
    image_asset TEXT,
    is_seed INTEGER NOT NULL DEFAULT 0,
    is_user INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE recipe_ingredients(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
    name_ar TEXT NOT NULL,
    name_en TEXT NOT NULL,
    quantity REAL NOT NULL CHECK(quantity > 0),
    unit TEXT NOT NULL,
    optional INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE recipe_steps(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
    step_no INTEGER NOT NULL CHECK(step_no > 0),
    text_ar TEXT NOT NULL,
    text_en TEXT NOT NULL,
    UNIQUE(recipe_id, step_no)
  )''',
  '''CREATE TABLE favorite_recipes(
    recipe_id INTEGER PRIMARY KEY REFERENCES recipes(id) ON DELETE CASCADE,
    created_at TEXT NOT NULL
  )''',
  '''CREATE TABLE meal_plans(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    period TEXT NOT NULL CHECK(period IN ('daily','weekly','monthly')),
    start_date TEXT NOT NULL,
    end_date TEXT NOT NULL,
    servings INTEGER NOT NULL CHECK(servings > 0),
    created_at TEXT NOT NULL,
    is_active INTEGER NOT NULL DEFAULT 1
  )''',
  '''CREATE TABLE meal_plan_items(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_id INTEGER NOT NULL REFERENCES meal_plans(id) ON DELETE CASCADE,
    recipe_id INTEGER REFERENCES recipes(id) ON DELETE SET NULL,
    custom_title TEXT,
    day TEXT NOT NULL,
    meal_type TEXT NOT NULL CHECK(meal_type IN ('breakfast','lunch','dinner','snack')),
    servings INTEGER NOT NULL CHECK(servings > 0),
    est_cost INTEGER NOT NULL DEFAULT 0 CHECK(est_cost >= 0),
    reason TEXT,
    cooked INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE shopping_lists(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    plan_id INTEGER REFERENCES meal_plans(id) ON DELETE SET NULL,
    title TEXT NOT NULL,
    created_at TEXT NOT NULL,
    is_active INTEGER NOT NULL DEFAULT 1
  )''',
  '''CREATE TABLE shopping_list_items(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    list_id INTEGER NOT NULL REFERENCES shopping_lists(id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    quantity REAL NOT NULL CHECK(quantity > 0),
    unit TEXT NOT NULL,
    est_price INTEGER NOT NULL DEFAULT 0 CHECK(est_price >= 0),
    suggested_store_id INTEGER REFERENCES stores(id) ON DELETE SET NULL,
    is_bought INTEGER NOT NULL DEFAULT 0,
    is_manual INTEGER NOT NULL DEFAULT 0
  )''',
  '''CREATE TABLE invoices(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    store_id INTEGER REFERENCES stores(id) ON DELETE SET NULL,
    image_path TEXT,
    raw_text TEXT,
    total INTEGER CHECK(total IS NULL OR total >= 0),
    scanned_at TEXT NOT NULL
  )''',
  '''CREATE TABLE purchases(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    store_id INTEGER REFERENCES stores(id) ON DELETE SET NULL,
    invoice_id INTEGER REFERENCES invoices(id) ON DELETE SET NULL,
    purchased_at TEXT NOT NULL,
    total INTEGER NOT NULL CHECK(total >= 0),
    payment_method TEXT,
    category_code TEXT,
    notes TEXT
  )''',
  '''CREATE TABLE purchase_items(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    purchase_id INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
    product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
    name TEXT NOT NULL,
    quantity REAL NOT NULL CHECK(quantity > 0),
    unit TEXT NOT NULL,
    unit_price INTEGER NOT NULL CHECK(unit_price >= 0),
    line_total INTEGER NOT NULL CHECK(line_total >= 0)
  )''',
  '''CREATE TABLE expenses(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    amount INTEGER NOT NULL CHECK(amount > 0),
    category_code TEXT,
    spent_at TEXT NOT NULL,
    note TEXT,
    purchase_id INTEGER REFERENCES purchases(id) ON DELETE CASCADE
  )''',
  '''CREATE TABLE notifications(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type TEXT NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    created_at TEXT NOT NULL,
    is_read INTEGER NOT NULL DEFAULT 0
  )''',
  'CREATE INDEX idx_expenses_date ON expenses(spent_at)',
  'CREATE INDEX idx_purchases_date ON purchases(purchased_at)',
  'CREATE INDEX idx_inventory_expiry ON inventory(expiry_date)',
  'CREATE INDEX idx_inventory_name ON inventory(name)',
  'CREATE INDEX idx_recipe_ing_recipe ON recipe_ingredients(recipe_id)',
  'CREATE INDEX idx_recipe_ing_product ON recipe_ingredients(product_id)',
  'CREATE INDEX idx_store_products_product ON store_products(product_id)',
  'CREATE INDEX idx_meal_items_plan_day ON meal_plan_items(plan_id, day)',
  'CREATE INDEX idx_shop_items_list ON shopping_list_items(list_id)',
  'CREATE INDEX idx_products_name ON products(name_ar, name_en)',
  'CREATE UNIQUE INDEX idx_products_code ON products(code) WHERE code IS NOT NULL',
];

/// Incremental migrations keyed by the version they upgrade TO. Never edit
/// shipped entries; append new ones so user data is preserved on update.
const Map<int, List<String>> migrations = {
  // v2: stable catalogue code on products so built-in items survive renames.
  2: [
    'ALTER TABLE products ADD COLUMN code TEXT',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_code ON products(code) WHERE code IS NOT NULL',
  ],
};
