import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { purchaseOrders, suppliers } from '@/db/schema';
import { eq, like, and, or, desc, asc, gte, lte } from 'drizzle-orm';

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

      const purchaseOrder = await db.select({
        id: purchaseOrders.id,
        supplierId: purchaseOrders.supplierId,
        orderDate: purchaseOrders.orderDate,
        totalAmount: purchaseOrders.totalAmount,
        status: purchaseOrders.status,
        createdAt: purchaseOrders.createdAt,
        updatedAt: purchaseOrders.updatedAt,
        supplier: {
          id: suppliers.id,
          name: suppliers.name,
          contact: suppliers.contact
        }
      })
      .from(purchaseOrders)
      .leftJoin(suppliers, eq(purchaseOrders.supplierId, suppliers.id))
      .where(eq(purchaseOrders.id, parseInt(id)))
      .limit(1);

      if (purchaseOrder.length === 0) {
        return NextResponse.json({ error: 'Purchase order not found' }, { status: 404 });
      }

      return NextResponse.json(purchaseOrder[0]);
    }

    // List with pagination and filtering
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const supplierId = searchParams.get('supplierId');
    const status = searchParams.get('status');
    const startDate = searchParams.get('startDate');
    const endDate = searchParams.get('endDate');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    let query = db.select({
      id: purchaseOrders.id,
      supplierId: purchaseOrders.supplierId,
      orderDate: purchaseOrders.orderDate,
      totalAmount: purchaseOrders.totalAmount,
      status: purchaseOrders.status,
      createdAt: purchaseOrders.createdAt,
      updatedAt: purchaseOrders.updatedAt,
      supplier: {
        id: suppliers.id,
        name: suppliers.name,
        contact: suppliers.contact
      }
    })
    .from(purchaseOrders)
    .leftJoin(suppliers, eq(purchaseOrders.supplierId, suppliers.id));

    // Build where conditions
    const conditions = [];
    
    if (supplierId) {
      conditions.push(eq(purchaseOrders.supplierId, parseInt(supplierId)));
    }
    
    if (status) {
      conditions.push(eq(purchaseOrders.status, status));
    }
    
    if (startDate) {
      conditions.push(gte(purchaseOrders.orderDate, startDate));
    }
    
    if (endDate) {
      conditions.push(lte(purchaseOrders.orderDate, endDate));
    }

    if (conditions.length > 0) {
      query = query.where(and(...conditions));
    }

    // Apply sorting
    const sortColumn = purchaseOrders[sort as keyof typeof purchaseOrders] || purchaseOrders.createdAt;
    if (order === 'asc') {
      query = query.orderBy(asc(sortColumn));
    } else {
      query = query.orderBy(desc(sortColumn));
    }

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
    const { supplierId, orderDate, totalAmount, status } = requestBody;

    // Validate required fields
    if (!supplierId) {
      return NextResponse.json({ 
        error: "Supplier ID is required",
        code: "MISSING_SUPPLIER_ID" 
      }, { status: 400 });
    }

    if (!orderDate) {
      return NextResponse.json({ 
        error: "Order date is required",
        code: "MISSING_ORDER_DATE" 
      }, { status: 400 });
    }

    // Validate supplierId is a valid integer
    if (isNaN(parseInt(supplierId))) {
      return NextResponse.json({ 
        error: "Supplier ID must be a valid number",
        code: "INVALID_SUPPLIER_ID" 
      }, { status: 400 });
    }

    // Validate supplier exists
    const supplier = await db.select()
      .from(suppliers)
      .where(eq(suppliers.id, parseInt(supplierId)))
      .limit(1);

    if (supplier.length === 0) {
      return NextResponse.json({ 
        error: "Supplier not found",
        code: "SUPPLIER_NOT_FOUND" 
      }, { status: 400 });
    }

    // Validate status if provided
    const validStatuses = ['pending', 'received', 'cancelled'];
    if (status && !validStatuses.includes(status)) {
      return NextResponse.json({ 
        error: "Status must be one of: pending, received, cancelled",
        code: "INVALID_STATUS" 
      }, { status: 400 });
    }

    // Create purchase order with defaults
    const insertData = {
      supplierId: parseInt(supplierId),
      orderDate: orderDate.trim(),
      totalAmount: totalAmount ? parseFloat(totalAmount) : 0,
      status: status || 'pending',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    };

    const newPurchaseOrder = await db.insert(purchaseOrders)
      .values(insertData)
      .returning();

    return NextResponse.json(newPurchaseOrder[0], { status: 201 });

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
    const { supplierId, orderDate, totalAmount, status } = requestBody;

    // Check if purchase order exists
    const existingOrder = await db.select()
      .from(purchaseOrders)
      .where(eq(purchaseOrders.id, parseInt(id)))
      .limit(1);

    if (existingOrder.length === 0) {
      return NextResponse.json({ error: 'Purchase order not found' }, { status: 404 });
    }

    // Validate supplierId if provided
    if (supplierId !== undefined) {
      if (isNaN(parseInt(supplierId))) {
        return NextResponse.json({ 
          error: "Supplier ID must be a valid number",
          code: "INVALID_SUPPLIER_ID" 
        }, { status: 400 });
      }

      const supplier = await db.select()
        .from(suppliers)
        .where(eq(suppliers.id, parseInt(supplierId)))
        .limit(1);

      if (supplier.length === 0) {
        return NextResponse.json({ 
          error: "Supplier not found",
          code: "SUPPLIER_NOT_FOUND" 
        }, { status: 400 });
      }
    }

    // Validate status if provided
    if (status !== undefined) {
      const validStatuses = ['pending', 'received', 'cancelled'];
      if (!validStatuses.includes(status)) {
        return NextResponse.json({ 
          error: "Status must be one of: pending, received, cancelled",
          code: "INVALID_STATUS" 
        }, { status: 400 });
      }
    }

    // Build update object
    const updates: any = {
      updatedAt: new Date().toISOString()
    };

    if (supplierId !== undefined) {
      updates.supplierId = parseInt(supplierId);
    }
    if (orderDate !== undefined) {
      updates.orderDate = orderDate.trim();
    }
    if (totalAmount !== undefined) {
      updates.totalAmount = parseFloat(totalAmount);
    }
    if (status !== undefined) {
      updates.status = status;
    }

    const updated = await db.update(purchaseOrders)
      .set(updates)
      .where(eq(purchaseOrders.id, parseInt(id)))
      .returning();

    if (updated.length === 0) {
      return NextResponse.json({ error: 'Purchase order not found' }, { status: 404 });
    }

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

    // Check if purchase order exists
    const existingOrder = await db.select()
      .from(purchaseOrders)
      .where(eq(purchaseOrders.id, parseInt(id)))
      .limit(1);

    if (existingOrder.length === 0) {
      return NextResponse.json({ error: 'Purchase order not found' }, { status: 404 });
    }

    const deleted = await db.delete(purchaseOrders)
      .where(eq(purchaseOrders.id, parseInt(id)))
      .returning();

    if (deleted.length === 0) {
      return NextResponse.json({ error: 'Purchase order not found' }, { status: 404 });
    }

    return NextResponse.json({
      message: 'Purchase order deleted successfully',
      deletedRecord: deleted[0]
    });

  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}