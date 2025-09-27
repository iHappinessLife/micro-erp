import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { salesOrderItems, salesOrders, products } from '@/db/schema';
import { eq, like, and, or, desc, asc } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');
    
    // Single record fetch
    if (id) {
      if (!id || isNaN(parseInt(id))) {
        return NextResponse.json({ 
          error: "Valid ID is required",
          code: "INVALID_ID" 
        }, { status: 400 });
      }

      const record = await db.select({
        id: salesOrderItems.id,
        salesOrderId: salesOrderItems.salesOrderId,
        productId: salesOrderItems.productId,
        quantity: salesOrderItems.quantity,
        unitPrice: salesOrderItems.unitPrice,
        createdAt: salesOrderItems.createdAt,
        updatedAt: salesOrderItems.updatedAt,
        product: {
          id: products.id,
          name: products.name,
          description: products.description,
          price: products.price,
          stockQuantity: products.stockQuantity
        },
        salesOrder: {
          id: salesOrders.id,
          customerId: salesOrders.customerId,
          orderDate: salesOrders.orderDate,
          totalAmount: salesOrders.totalAmount,
          status: salesOrders.status
        }
      })
      .from(salesOrderItems)
      .leftJoin(products, eq(salesOrderItems.productId, products.id))
      .leftJoin(salesOrders, eq(salesOrderItems.salesOrderId, salesOrders.id))
      .where(eq(salesOrderItems.id, parseInt(id)))
      .limit(1);

      if (record.length === 0) {
        return NextResponse.json({ error: 'Sales order item not found' }, { status: 404 });
      }

      return NextResponse.json(record[0]);
    }

    // List with pagination and filtering
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const search = searchParams.get('search');
    const salesOrderId = searchParams.get('salesOrderId');
    const productId = searchParams.get('productId');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    let query = db.select({
      id: salesOrderItems.id,
      salesOrderId: salesOrderItems.salesOrderId,
      productId: salesOrderItems.productId,
      quantity: salesOrderItems.quantity,
      unitPrice: salesOrderItems.unitPrice,
      createdAt: salesOrderItems.createdAt,
      updatedAt: salesOrderItems.updatedAt,
      product: {
        id: products.id,
        name: products.name,
        description: products.description,
        price: products.price
      },
      salesOrder: {
        id: salesOrders.id,
        customerId: salesOrders.customerId,
        orderDate: salesOrders.orderDate,
        status: salesOrders.status
      }
    })
    .from(salesOrderItems)
    .leftJoin(products, eq(salesOrderItems.productId, products.id))
    .leftJoin(salesOrders, eq(salesOrderItems.salesOrderId, salesOrders.id));

    // Build where conditions
    const conditions = [];

    if (salesOrderId && !isNaN(parseInt(salesOrderId))) {
      conditions.push(eq(salesOrderItems.salesOrderId, parseInt(salesOrderId)));
    }

    if (productId && !isNaN(parseInt(productId))) {
      conditions.push(eq(salesOrderItems.productId, parseInt(productId)));
    }

    if (search) {
      conditions.push(
        or(
          like(products.name, `%${search}%`),
          like(products.description, `%${search}%`)
        )
      );
    }

    if (conditions.length > 0) {
      query = query.where(and(...conditions));
    }

    // Apply sorting
    const sortField = sort === 'quantity' ? salesOrderItems.quantity :
                     sort === 'unitPrice' ? salesOrderItems.unitPrice :
                     sort === 'updatedAt' ? salesOrderItems.updatedAt :
                     salesOrderItems.createdAt;

    query = order === 'asc' ? query.orderBy(asc(sortField)) : query.orderBy(desc(sortField));

    const results = await query.limit(limit).offset(offset);

    return NextResponse.json(results);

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
    const { salesOrderId, productId, quantity, unitPrice } = requestBody;

    // Validate required fields
    if (!salesOrderId) {
      return NextResponse.json({ 
        error: "Sales order ID is required",
        code: "MISSING_SALES_ORDER_ID" 
      }, { status: 400 });
    }

    if (!productId) {
      return NextResponse.json({ 
        error: "Product ID is required",
        code: "MISSING_PRODUCT_ID" 
      }, { status: 400 });
    }

    if (!quantity) {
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
    if (isNaN(parseInt(salesOrderId))) {
      return NextResponse.json({ 
        error: "Valid sales order ID is required",
        code: "INVALID_SALES_ORDER_ID" 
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
        error: "Quantity must be a positive number",
        code: "INVALID_QUANTITY" 
      }, { status: 400 });
    }

    if (isNaN(parseFloat(unitPrice)) || parseFloat(unitPrice) <= 0) {
      return NextResponse.json({ 
        error: "Unit price must be a positive number",
        code: "INVALID_UNIT_PRICE" 
      }, { status: 400 });
    }

    // Validate that sales order exists
    const salesOrderExists = await db.select()
      .from(salesOrders)
      .where(eq(salesOrders.id, parseInt(salesOrderId)))
      .limit(1);

    if (salesOrderExists.length === 0) {
      return NextResponse.json({ 
        error: "Sales order not found",
        code: "SALES_ORDER_NOT_FOUND" 
      }, { status: 400 });
    }

    // Validate that product exists
    const productExists = await db.select()
      .from(products)
      .where(eq(products.id, parseInt(productId)))
      .limit(1);

    if (productExists.length === 0) {
      return NextResponse.json({ 
        error: "Product not found",
        code: "PRODUCT_NOT_FOUND" 
      }, { status: 400 });
    }

    const insertData = {
      salesOrderId: parseInt(salesOrderId),
      productId: parseInt(productId),
      quantity: parseInt(quantity),
      unitPrice: parseFloat(unitPrice),
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    };

    const newRecord = await db.insert(salesOrderItems)
      .values(insertData)
      .returning();

    return NextResponse.json(newRecord[0], { status: 201 });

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
    const { salesOrderId, productId, quantity, unitPrice } = requestBody;

    // Check if record exists
    const existingRecord = await db.select()
      .from(salesOrderItems)
      .where(eq(salesOrderItems.id, parseInt(id)))
      .limit(1);

    if (existingRecord.length === 0) {
      return NextResponse.json({ error: 'Sales order item not found' }, { status: 404 });
    }

    // Validate fields if provided
    const updates: any = {};

    if (salesOrderId !== undefined) {
      if (isNaN(parseInt(salesOrderId))) {
        return NextResponse.json({ 
          error: "Valid sales order ID is required",
          code: "INVALID_SALES_ORDER_ID" 
        }, { status: 400 });
      }

      // Validate that sales order exists
      const salesOrderExists = await db.select()
        .from(salesOrders)
        .where(eq(salesOrders.id, parseInt(salesOrderId)))
        .limit(1);

      if (salesOrderExists.length === 0) {
        return NextResponse.json({ 
          error: "Sales order not found",
          code: "SALES_ORDER_NOT_FOUND" 
        }, { status: 400 });
      }

      updates.salesOrderId = parseInt(salesOrderId);
    }

    if (productId !== undefined) {
      if (isNaN(parseInt(productId))) {
        return NextResponse.json({ 
          error: "Valid product ID is required",
          code: "INVALID_PRODUCT_ID" 
        }, { status: 400 });
      }

      // Validate that product exists
      const productExists = await db.select()
        .from(products)
        .where(eq(products.id, parseInt(productId)))
        .limit(1);

      if (productExists.length === 0) {
        return NextResponse.json({ 
          error: "Product not found",
          code: "PRODUCT_NOT_FOUND" 
        }, { status: 400 });
      }

      updates.productId = parseInt(productId);
    }

    if (quantity !== undefined) {
      if (isNaN(parseInt(quantity)) || parseInt(quantity) <= 0) {
        return NextResponse.json({ 
          error: "Quantity must be a positive number",
          code: "INVALID_QUANTITY" 
        }, { status: 400 });
      }
      updates.quantity = parseInt(quantity);
    }

    if (unitPrice !== undefined) {
      if (isNaN(parseFloat(unitPrice)) || parseFloat(unitPrice) <= 0) {
        return NextResponse.json({ 
          error: "Unit price must be a positive number",
          code: "INVALID_UNIT_PRICE" 
        }, { status: 400 });
      }
      updates.unitPrice = parseFloat(unitPrice);
    }

    updates.updatedAt = new Date().toISOString();

    const updated = await db.update(salesOrderItems)
      .set(updates)
      .where(eq(salesOrderItems.id, parseInt(id)))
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

    // Check if record exists
    const existingRecord = await db.select()
      .from(salesOrderItems)
      .where(eq(salesOrderItems.id, parseInt(id)))
      .limit(1);

    if (existingRecord.length === 0) {
      return NextResponse.json({ error: 'Sales order item not found' }, { status: 404 });
    }

    const deleted = await db.delete(salesOrderItems)
      .where(eq(salesOrderItems.id, parseInt(id)))
      .returning();

    return NextResponse.json({
      message: "Sales order item deleted successfully",
      deletedRecord: deleted[0]
    });

  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}