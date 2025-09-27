import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { salesOrders, customers } from '@/db/schema';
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

      const record = await db.select({
        id: salesOrders.id,
        customerId: salesOrders.customerId,
        orderDate: salesOrders.orderDate,
        totalAmount: salesOrders.totalAmount,
        status: salesOrders.status,
        createdAt: salesOrders.createdAt,
        updatedAt: salesOrders.updatedAt,
        customer: {
          id: customers.id,
          name: customers.name,
          contact: customers.contact
        }
      })
      .from(salesOrders)
      .leftJoin(customers, eq(salesOrders.customerId, customers.id))
      .where(eq(salesOrders.id, parseInt(id)))
      .limit(1);

      if (record.length === 0) {
        return NextResponse.json({ error: 'Sales order not found' }, { status: 404 });
      }

      return NextResponse.json(record[0]);
    }

    // List with pagination and filtering
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const search = searchParams.get('search');
    const customerId = searchParams.get('customerId');
    const status = searchParams.get('status');
    const startDate = searchParams.get('startDate');
    const endDate = searchParams.get('endDate');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    let query = db.select({
      id: salesOrders.id,
      customerId: salesOrders.customerId,
      orderDate: salesOrders.orderDate,
      totalAmount: salesOrders.totalAmount,
      status: salesOrders.status,
      createdAt: salesOrders.createdAt,
      updatedAt: salesOrders.updatedAt,
      customer: {
        id: customers.id,
        name: customers.name,
        contact: customers.contact
      }
    })
    .from(salesOrders)
    .leftJoin(customers, eq(salesOrders.customerId, customers.id));

    const conditions = [];

    if (search) {
      conditions.push(
        or(
          like(customers.name, `%${search}%`),
          like(salesOrders.status, `%${search}%`)
        )
      );
    }

    if (customerId && !isNaN(parseInt(customerId))) {
      conditions.push(eq(salesOrders.customerId, parseInt(customerId)));
    }

    if (status) {
      conditions.push(eq(salesOrders.status, status));
    }

    if (startDate) {
      conditions.push(gte(salesOrders.orderDate, startDate));
    }

    if (endDate) {
      conditions.push(lte(salesOrders.orderDate, endDate));
    }

    if (conditions.length > 0) {
      query = query.where(and(...conditions));
    }

    // Apply sorting
    const orderDirection = order === 'asc' ? asc : desc;
    if (sort === 'orderDate') {
      query = query.orderBy(orderDirection(salesOrders.orderDate));
    } else if (sort === 'totalAmount') {
      query = query.orderBy(orderDirection(salesOrders.totalAmount));
    } else if (sort === 'status') {
      query = query.orderBy(orderDirection(salesOrders.status));
    } else {
      query = query.orderBy(orderDirection(salesOrders.createdAt));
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
    const { customerId, orderDate, totalAmount, status } = requestBody;

    // Validate required fields
    if (!customerId) {
      return NextResponse.json({ 
        error: "Customer ID is required",
        code: "MISSING_CUSTOMER_ID" 
      }, { status: 400 });
    }

    if (!orderDate) {
      return NextResponse.json({ 
        error: "Order date is required",
        code: "MISSING_ORDER_DATE" 
      }, { status: 400 });
    }

    // Validate customerId is a valid integer
    if (isNaN(parseInt(customerId))) {
      return NextResponse.json({ 
        error: "Valid customer ID is required",
        code: "INVALID_CUSTOMER_ID" 
      }, { status: 400 });
    }

    // Validate customer exists
    const customerExists = await db.select({ id: customers.id })
      .from(customers)
      .where(eq(customers.id, parseInt(customerId)))
      .limit(1);

    if (customerExists.length === 0) {
      return NextResponse.json({ 
        error: "Customer not found",
        code: "CUSTOMER_NOT_FOUND" 
      }, { status: 400 });
    }

    // Validate status if provided
    const validStatuses = ['pending', 'shipped', 'delivered', 'cancelled'];
    if (status && !validStatuses.includes(status)) {
      return NextResponse.json({ 
        error: "Status must be one of: " + validStatuses.join(', '),
        code: "INVALID_STATUS" 
      }, { status: 400 });
    }

    // Prepare insert data with defaults
    const insertData = {
      customerId: parseInt(customerId),
      orderDate: orderDate.trim(),
      totalAmount: totalAmount ? parseFloat(totalAmount) : 0,
      status: status || 'pending',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    };

    const newRecord = await db.insert(salesOrders)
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
    const { customerId, orderDate, totalAmount, status } = requestBody;

    // Check if record exists
    const existingRecord = await db.select()
      .from(salesOrders)
      .where(eq(salesOrders.id, parseInt(id)))
      .limit(1);

    if (existingRecord.length === 0) {
      return NextResponse.json({ error: 'Sales order not found' }, { status: 404 });
    }

    // Validate customerId if provided
    if (customerId !== undefined) {
      if (isNaN(parseInt(customerId))) {
        return NextResponse.json({ 
          error: "Valid customer ID is required",
          code: "INVALID_CUSTOMER_ID" 
        }, { status: 400 });
      }

      // Validate customer exists
      const customerExists = await db.select({ id: customers.id })
        .from(customers)
        .where(eq(customers.id, parseInt(customerId)))
        .limit(1);

      if (customerExists.length === 0) {
        return NextResponse.json({ 
          error: "Customer not found",
          code: "CUSTOMER_NOT_FOUND" 
        }, { status: 400 });
      }
    }

    // Validate status if provided
    if (status !== undefined) {
      const validStatuses = ['pending', 'shipped', 'delivered', 'cancelled'];
      if (!validStatuses.includes(status)) {
        return NextResponse.json({ 
          error: "Status must be one of: " + validStatuses.join(', '),
          code: "INVALID_STATUS" 
        }, { status: 400 });
      }
    }

    // Prepare update data
    const updates: any = {
      updatedAt: new Date().toISOString()
    };

    if (customerId !== undefined) updates.customerId = parseInt(customerId);
    if (orderDate !== undefined) updates.orderDate = orderDate.trim();
    if (totalAmount !== undefined) updates.totalAmount = parseFloat(totalAmount);
    if (status !== undefined) updates.status = status;

    const updated = await db.update(salesOrders)
      .set(updates)
      .where(eq(salesOrders.id, parseInt(id)))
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
      .from(salesOrders)
      .where(eq(salesOrders.id, parseInt(id)))
      .limit(1);

    if (existingRecord.length === 0) {
      return NextResponse.json({ error: 'Sales order not found' }, { status: 404 });
    }

    const deleted = await db.delete(salesOrders)
      .where(eq(salesOrders.id, parseInt(id)))
      .returning();

    return NextResponse.json({ 
      message: 'Sales order deleted successfully',
      deleted: deleted[0]
    });
  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}