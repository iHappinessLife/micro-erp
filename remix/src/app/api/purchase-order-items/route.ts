import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { purchaseOrderItems, purchaseOrders, products } from '@/db/schema';
import { eq, and, desc, asc } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const purchaseOrderId = searchParams.get('purchaseOrderId');
    const productId = searchParams.get('productId');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    // Single item fetch with relations
    if (id) {
      if (isNaN(parseInt(id))) {
        return NextResponse.json({ 
          error: "Valid ID is required",
          code: "INVALID_ID" 
        }, { status: 400 });
      }

      const item = await db.select({
        id: purchaseOrderItems.id,
        purchaseOrderId: purchaseOrderItems.purchaseOrderId,
        productId: purchaseOrderItems.productId,
        quantity: purchaseOrderItems.quantity,
        unitPrice: purchaseOrderItems.unitPrice,
        createdAt: purchaseOrderItems.createdAt,
        updatedAt: purchaseOrderItems.updatedAt,
        product: {
          id: products.id,
          name: products.name,
          description: products.description,
          price: products.price,
          stockQuantity: products.stockQuantity
        },
        purchaseOrder: {
          id: purchaseOrders.id,
          supplierId: purchaseOrders.supplierId,
          orderDate: purchaseOrders.orderDate,
          totalAmount: purchaseOrders.totalAmount,
          status: purchaseOrders.status
        }
      })
      .from(purchaseOrderItems)
      .leftJoin(products, eq(purchaseOrderItems.productId, products.id))
      .leftJoin(purchaseOrders, eq(purchaseOrderItems.purchaseOrderId, purchaseOrders.id))
      .where(eq(purchaseOrderItems.id, parseInt(id)))
      .limit(1);

      if (item.length === 0) {
        return NextResponse.json({ error: 'Purchase order item not found' }, { status: 404 });
      }

      return NextResponse.json(item[0]);
    }

    // List items with filtering
    let query = db.select().from(purchaseOrderItems);
    const conditions = [];

    if (purchaseOrderId) {
      if (isNaN(parseInt(purchaseOrderId))) {
        return NextResponse.json({ 
          error: "Valid purchase order ID is required",
          code: "INVALID_PURCHASE_ORDER_ID" 
        }, { status: 400 });
      }
      conditions.push(eq(purchaseOrderItems.purchaseOrderId, parseInt(purchaseOrderId)));
    }

    if (productId) {
      if (isNaN(parseInt(productId))) {
        return NextResponse.json({ 
          error: "Valid product ID is required",
          code: "INVALID_PRODUCT_ID" 
        }, { status: 400 });
      }
      conditions.push(eq(purchaseOrderItems.productId, parseInt(productId)));
    }

    if (conditions.length > 0) {
      query = query.where(and(...conditions));
    }

    // Apply sorting
    const orderDirection = order === 'asc' ? asc : desc;
    const sortField = purchaseOrderItems[sort as keyof typeof purchaseOrderItems] || purchaseOrderItems.createdAt;
    query = query.orderBy(orderDirection(sortField));

    const items = await query.limit(limit).offset(offset);
    return NextResponse.json(items);
  } catch (error) {
    console.error('GET error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function POST(request: NextRequest) {
  try {
    const requestBody = await request.json();
    const { purchaseOrderId, productId, quantity, unitPrice } = requestBody;

    // Validate required fields
    if (!purchaseOrderId) {
      return NextResponse.json({ 
        error: "Purchase order ID is required",
        code: "MISSING_PURCHASE_ORDER_ID" 
      }, { status: 400 });
    }

    if (!productId) {
      return NextResponse.json({ 
        error: "Product ID is required",
        code: "MISSING_PRODUCT_ID" 
      }, { status: 400 });
    }

    if (quantity === undefined || quantity === null) {
      return NextResponse.json({ 
        error: "Quantity is required",
        code: "MISSING_QUANTITY" 
      }, { status: 400 });
    }

    if (unitPrice === undefined || unitPrice === null) {
      return NextResponse.json({ 
        error: "Unit price is required",
        code: "MISSING_UNIT_PRICE" 
      }, { status: 400 });
    }

    // Validate field types and values
    if (isNaN(parseInt(purchaseOrderId))) {
      return NextResponse.json({ 
        error: "Valid purchase order ID is required",
        code: "INVALID_PURCHASE_ORDER_ID" 
      }, { status: 400 });
    }

    if (isNaN(parseInt(productId))) {
      return NextResponse.json({ 
        error: "Valid product ID is required",
        code: "INVALID_PRODUCT_ID" 
      }, { status: 400 });
    }

    if (isNaN(parseInt(quantity)) || parseInt(quantity) <= 0) {
      return NextResponse.json({ 
        error: "Quantity must be a positive integer",
        code: "INVALID_QUANTITY" 
      }, { status: 400 });
    }

    if (isNaN(parseFloat(unitPrice)) || parseFloat(unitPrice) <= 0) {
      return NextResponse.json({ 
        error: "Unit price must be a positive number",
        code: "INVALID_UNIT_PRICE" 
      }, { status: 400 });
    }

    // Validate purchase order exists
    const existingPurchaseOrder = await db.select()
      .from(purchaseOrders)
      .where(eq(purchaseOrders.id, parseInt(purchaseOrderId)))
      .limit(1);

    if (existingPurchaseOrder.length === 0) {
      return NextResponse.json({ 
        error: "Purchase order not found",
        code: "PURCHASE_ORDER_NOT_FOUND" 
      }, { status: 400 });
    }

    // Validate product exists
    const existingProduct = await db.select()
      .from(products)
      .where(eq(products.id, parseInt(productId)))
      .limit(1);

    if (existingProduct.length === 0) {
      return NextResponse.json({ 
        error: "Product not found",
        code: "PRODUCT_NOT_FOUND" 
      }, { status: 400 });
    }

    const now = new Date().toISOString();
    const newItem = await db.insert(purchaseOrderItems)
      .values({
        purchaseOrderId: parseInt(purchaseOrderId),
        productId: parseInt(productId),
        quantity: parseInt(quantity),
        unitPrice: parseFloat(unitPrice),
        createdAt: now,
        updatedAt: now
      })
      .returning();

    return NextResponse.json(newItem[0], { status: 201 });
  } catch (error) {
    console.error('POST error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function PUT(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');

    if (!id || isNaN(parseInt(id))) {
      return NextResponse.json({ 
        error: "Valid ID is required",
        code: "INVALID_ID" 
      }, { status: 400 });
    }

    const requestBody = await request.json();
    const { purchaseOrderId, productId, quantity, unitPrice } = requestBody;

    // Check if item exists
    const existingItem = await db.select()
      .from(purchaseOrderItems)
      .where(eq(purchaseOrderItems.id, parseInt(id)))
      .limit(1);

    if (existingItem.length === 0) {
      return NextResponse.json({ error: 'Purchase order item not found' }, { status: 404 });
    }

    const updates: any = {
      updatedAt: new Date().toISOString()
    };

    // Validate and update purchaseOrderId if provided
    if (purchaseOrderId !== undefined) {
      if (isNaN(parseInt(purchaseOrderId))) {
        return NextResponse.json({ 
          error: "Valid purchase order ID is required",
          code: "INVALID_PURCHASE_ORDER_ID" 
        }, { status: 400 });
      }

      const existingPurchaseOrder = await db.select()
        .from(purchaseOrders)
        .where(eq(purchaseOrders.id, parseInt(purchaseOrderId)))
        .limit(1);

      if (existingPurchaseOrder.length === 0) {
        return NextResponse.json({ 
          error: "Purchase order not found",
          code: "PURCHASE_ORDER_NOT_FOUND" 
        }, { status: 400 });
      }

      updates.purchaseOrderId = parseInt(purchaseOrderId);
    }

    // Validate and update productId if provided
    if (productId !== undefined) {
      if (isNaN(parseInt(productId))) {
        return NextResponse.json({ 
          error: "Valid product ID is required",
          code: "INVALID_PRODUCT_ID" 
        }, { status: 400 });
      }

      const existingProduct = await db.select()
        .from(products)
        .where(eq(products.id, parseInt(productId)))
        .limit(1);

      if (existingProduct.length === 0) {
        return NextResponse.json({ 
          error: "Product not found",
          code: "PRODUCT_NOT_FOUND" 
        }, { status: 400 });
      }

      updates.productId = parseInt(productId);
    }

    // Validate and update quantity if provided
    if (quantity !== undefined) {
      if (isNaN(parseInt(quantity)) || parseInt(quantity) <= 0) {
        return NextResponse.json({ 
          error: "Quantity must be a positive integer",
          code: "INVALID_QUANTITY" 
        }, { status: 400 });
      }
      updates.quantity = parseInt(quantity);
    }

    // Validate and update unitPrice if provided
    if (unitPrice !== undefined) {
      if (isNaN(parseFloat(unitPrice)) || parseFloat(unitPrice) <= 0) {
        return NextResponse.json({ 
          error: "Unit price must be a positive number",
          code: "INVALID_UNIT_PRICE" 
        }, { status: 400 });
      }
      updates.unitPrice = parseFloat(unitPrice);
    }

    const updated = await db.update(purchaseOrderItems)
      .set(updates)
      .where(eq(purchaseOrderItems.id, parseInt(id)))
      .returning();

    return NextResponse.json(updated[0]);
  } catch (error) {
    console.error('PUT error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}

export async function DELETE(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');

    if (!id || isNaN(parseInt(id))) {
      return NextResponse.json({ 
        error: "Valid ID is required",
        code: "INVALID_ID" 
      }, { status: 400 });
    }

    // Check if item exists
    const existingItem = await db.select()
      .from(purchaseOrderItems)
      .where(eq(purchaseOrderItems.id, parseInt(id)))
      .limit(1);

    if (existingItem.length === 0) {
      return NextResponse.json({ error: 'Purchase order item not found' }, { status: 404 });
    }

    const deleted = await db.delete(purchaseOrderItems)
      .where(eq(purchaseOrderItems.id, parseInt(id)))
      .returning();

    return NextResponse.json({ 
      message: 'Purchase order item deleted successfully',
      deleted: deleted[0] 
    });
  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}