const db = require('../config/database');
const { GUEST_RESTRICTION_MESSAGE } = require('../middleware/auth');

const getCartItemsForUser = async (connection, userId) => {
  const [items] = await connection.query(
    `SELECT
       c.product_id,
       c.quantity,
       p.id,
       p.title,
       p.description,
       p.price,
       p.category,
       p.image_url,
       p.stock
     FROM cart_items c
     JOIN products p ON p.id = c.product_id
     WHERE c.user_id = ?
     ORDER BY c.created_at ASC`,
    [userId]
  );

  return items;
};

exports.getCart = async (req, res) => {
  try {
    const connection = await db.getConnection();
    const items = await getCartItemsForUser(connection, req.user.id);
    connection.release();

    return res.status(200).json({ items });
  } catch (error) {
    console.error('Get cart error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.addCartItem = async (req, res) => {
  let connection;
  try {
    const { product_id, quantity } = req.body;
    const qty = Math.max(1, Number(quantity) || 1);
    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    if (!product_id) {
      return res.status(400).json({ message: 'product_id is required' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [products] = await connection.query(
      'SELECT id, stock FROM products WHERE id = ? FOR UPDATE',
      [product_id]
    );

    if (products.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Product not found' });
    }

    const currentStock = Number(products[0].stock) || 0;
    if (currentStock < qty) {
      await connection.rollback();
      connection.release();
      return res.status(400).json({ message: 'Not enough stock available' });
    }

    await connection.query(
      `INSERT INTO cart_items (user_id, product_id, quantity)
       VALUES (?, ?, ?)
       ON DUPLICATE KEY UPDATE quantity = quantity + VALUES(quantity), updated_at = CURRENT_TIMESTAMP`,
      [req.user.id, product_id, qty]
    );

    await connection.query(
      'UPDATE products SET stock = stock - ? WHERE id = ?',
      [qty, product_id]
    );

    const items = await getCartItemsForUser(connection, req.user.id);
    await connection.commit();
    connection.release();

    return res.status(200).json({ message: 'Cart updated', items });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Add cart item error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.updateCartItem = async (req, res) => {
  let connection;
  try {
    const { productId } = req.params;
    const quantity = Number(req.body.quantity);
    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    if (!Number.isFinite(quantity)) {
      return res.status(400).json({ message: 'quantity is required' });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [cartRows] = await connection.query(
      'SELECT quantity FROM cart_items WHERE user_id = ? AND product_id = ? FOR UPDATE',
      [req.user.id, productId]
    );
    const currentCartQuantity =
      cartRows.length > 0 ? Number(cartRows[0].quantity) || 0 : 0;

    const [products] = await connection.query(
      'SELECT id, stock FROM products WHERE id = ? FOR UPDATE',
      [productId]
    );
    if (products.length === 0) {
      await connection.rollback();
      connection.release();
      return res.status(404).json({ message: 'Product not found' });
    }
    const currentStock = Number(products[0].stock) || 0;

    if (quantity <= 0) {
      if (currentCartQuantity > 0) {
        await connection.query(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [currentCartQuantity, productId]
        );
      }
      await connection.query(
        'DELETE FROM cart_items WHERE user_id = ? AND product_id = ?',
        [req.user.id, productId]
      );
    } else {
      const delta = quantity - currentCartQuantity;
      if (delta > 0) {
        if (currentStock < delta) {
          await connection.rollback();
          connection.release();
          return res.status(400).json({ message: 'Not enough stock available' });
        }
        await connection.query(
          'UPDATE products SET stock = stock - ? WHERE id = ?',
          [delta, productId]
        );
      } else if (delta < 0) {
        await connection.query(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [Math.abs(delta), productId]
        );
      }

      if (currentCartQuantity > 0) {
        await connection.query(
          'UPDATE cart_items SET quantity = ?, updated_at = CURRENT_TIMESTAMP WHERE user_id = ? AND product_id = ?',
          [quantity, req.user.id, productId]
        );
      } else {
        await connection.query(
          'INSERT INTO cart_items (user_id, product_id, quantity) VALUES (?, ?, ?)',
          [req.user.id, productId, quantity]
        );
      }
    }

    const items = await getCartItemsForUser(connection, req.user.id);
    await connection.commit();
    connection.release();

    return res.status(200).json({ message: 'Cart updated', items });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Update cart item error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.removeCartItem = async (req, res) => {
  let connection;
  try {
    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }
    connection = await db.getConnection();
    await connection.beginTransaction();

    const [cartRows] = await connection.query(
      'SELECT quantity FROM cart_items WHERE user_id = ? AND product_id = ? FOR UPDATE',
      [req.user.id, req.params.productId]
    );

    if (cartRows.length > 0) {
      const quantity = Number(cartRows[0].quantity) || 0;
      if (quantity > 0) {
        await connection.query(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [quantity, req.params.productId]
        );
      }
    }

    await connection.query(
      'DELETE FROM cart_items WHERE user_id = ? AND product_id = ?',
      [req.user.id, req.params.productId]
    );

    const items = await getCartItemsForUser(connection, req.user.id);
    await connection.commit();
    connection.release();

    return res.status(200).json({ message: 'Item removed', items });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Remove cart item error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};

exports.clearCart = async (req, res) => {
  let connection;
  try {
    if (req.user?.role === 'guest') {
      return res.status(403).json({ message: GUEST_RESTRICTION_MESSAGE });
    }

    connection = await db.getConnection();
    await connection.beginTransaction();

    const [cartRows] = await connection.query(
      'SELECT product_id, quantity FROM cart_items WHERE user_id = ? FOR UPDATE',
      [req.user.id]
    );

    for (const row of cartRows) {
      const quantity = Number(row.quantity) || 0;
      if (quantity > 0) {
        await connection.query(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [quantity, row.product_id]
        );
      }
    }

    await connection.query('DELETE FROM cart_items WHERE user_id = ?', [req.user.id]);
    await connection.commit();
    connection.release();

    return res.status(200).json({ message: 'Cart cleared', items: [] });
  } catch (error) {
    if (connection) {
      try {
        await connection.rollback();
      } catch (_) {}
      connection.release();
    }
    console.error('Clear cart error:', error);
    return res.status(500).json({ message: 'Server error', error: error.message });
  }
};
