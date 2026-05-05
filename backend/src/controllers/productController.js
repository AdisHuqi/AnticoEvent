const db = require('../config/database');

exports.getAllProducts = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const [products] = await connection.query('SELECT * FROM products ORDER BY created_at DESC');
    connection.release();

    return res.status(200).json({ products });
  } catch (error) {
    console.error('Get products error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getProductById = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    const [products] = await connection.query('SELECT * FROM products WHERE id = ?', [id]);

    if (products.length === 0) {
      connection.release();
      return res.status(404).json({ message: 'Product not found' });
    }

    connection.release();
    return res.status(200).json({ product: products[0] });
  } catch (error) {
    console.error('Get product error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.getProductsByCategory = async (req, res) => {
  try {
    const { category } = req.params;
    const connection = await db.getConnection();

    const [products] = await connection.query(
      'SELECT * FROM products WHERE category = ? ORDER BY created_at DESC',
      [category]
    );

    connection.release();
    return res.status(200).json({ products });
  } catch (error) {
    console.error('Get products by category error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.createProduct = async (req, res) => {
  try {
    const { title, description, price, coin_price, category, image_url, stock } = req.body;
    const adminId = req.admin.id;

    if (!title || !price) {
      return res.status(400).json({ message: 'Title and price are required' });
    }

    const connection = await db.getConnection();

    const [result] = await connection.query(
      'INSERT INTO products (title, description, price, coin_price, category, image_url, stock, created_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [title, description, price, coin_price, category, image_url, stock || 0, adminId]
    );

    connection.release();
    return res.status(201).json({ message: 'Product created successfully', productId: result.insertId });
  } catch (error) {
    console.error('Create product error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateProduct = async (req, res) => {
  try {
    const { id } = req.params;
    const { title, description, price, coin_price, category, image_url, stock } = req.body;

    const connection = await db.getConnection();

    await connection.query(
      'UPDATE products SET title = ?, description = ?, price = ?, coin_price = ?, category = ?, image_url = ?, stock = ? WHERE id = ?',
      [title, description, price, coin_price, category, image_url, stock, id]
    );

    connection.release();
    return res.status(200).json({ message: 'Product updated successfully' });
  } catch (error) {
    console.error('Update product error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.deleteProduct = async (req, res) => {
  try {
    const { id } = req.params;
    const connection = await db.getConnection();

    await connection.query('DELETE FROM products WHERE id = ?', [id]);

    connection.release();
    return res.status(200).json({ message: 'Product deleted successfully' });
  } catch (error) {
    console.error('Delete product error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
