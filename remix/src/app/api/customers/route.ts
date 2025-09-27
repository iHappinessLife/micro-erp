import { NextRequest, NextResponse } from 'next/server';
import { db } from '@/db';
import { customers } from '@/db/schema';
import { eq, like, desc } from 'drizzle-orm';

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const id = searchParams.get('id');

    // Single customer by ID
    if (id) {
      if (!id || isNaN(parseInt(id))) {
        return NextResponse.json({ 
          error: "Valid ID is required",
          code: "INVALID_ID" 
        }, { status: 400 });
      }

      const customer = await db.select()
        .from(customers)
        .where(eq(customers.id, parseInt(id)))
        .limit(1);

      if (customer.length === 0) {
        return NextResponse.json({ 
          error: 'Customer not found',
          code: "CUSTOMER_NOT_FOUND" 
        }, { status: 404 });
      }

      return NextResponse.json(customer[0]);
    }

    // List customers with pagination and search
    const limit = Math.min(parseInt(searchParams.get('limit') || '10'), 100);
    const offset = parseInt(searchParams.get('offset') || '0');
    const search = searchParams.get('search');
    const sort = searchParams.get('sort') || 'createdAt';
    const order = searchParams.get('order') || 'desc';

    let query = db.select().from(customers);

    if (search) {
      query = query.where(like(customers.name, `%${search}%`));
    }

    // Add sorting
    const sortColumn = sort === 'name' ? customers.name : customers.createdAt;
    const sortOrder = order === 'asc' ? sortColumn : desc(sortColumn);
    query = query.orderBy(sortOrder);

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
    const { name, contact } = requestBody;

    // Validate required fields
    if (!name || typeof name !== 'string' || name.trim() === '') {
      return NextResponse.json({ 
        error: "Name is required and must be a non-empty string",
        code: "MISSING_REQUIRED_FIELD" 
      }, { status: 400 });
    }

    // Sanitize inputs
    const sanitizedName = name.trim();
    const sanitizedContact = contact ? contact.trim() : null;

    const newCustomer = await db.insert(customers)
      .values({
        name: sanitizedName,
        contact: sanitizedContact,
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      })
      .returning();

    return NextResponse.json(newCustomer[0], { status: 201 });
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
    const { name, contact } = requestBody;

    // Check if record exists
    const existingCustomer = await db.select()
      .from(customers)
      .where(eq(customers.id, parseInt(id)))
      .limit(1);

    if (existingCustomer.length === 0) {
      return NextResponse.json({ 
        error: 'Customer not found',
        code: "CUSTOMER_NOT_FOUND" 
      }, { status: 404 });
    }

    // Validate name if provided
    if (name !== undefined && (typeof name !== 'string' || name.trim() === '')) {
      return NextResponse.json({ 
        error: "Name must be a non-empty string",
        code: "INVALID_NAME" 
      }, { status: 400 });
    }

    // Prepare update data
    const updates: any = {
      updatedAt: new Date().toISOString()
    };

    if (name !== undefined) {
      updates.name = name.trim();
    }

    if (contact !== undefined) {
      updates.contact = contact ? contact.trim() : null;
    }

    const updatedCustomer = await db.update(customers)
      .set(updates)
      .where(eq(customers.id, parseInt(id)))
      .returning();

    if (updatedCustomer.length === 0) {
      return NextResponse.json({ 
        error: 'Customer not found',
        code: "CUSTOMER_NOT_FOUND" 
      }, { status: 404 });
    }

    return NextResponse.json(updatedCustomer[0]);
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
    const existingCustomer = await db.select()
      .from(customers)
      .where(eq(customers.id, parseInt(id)))
      .limit(1);

    if (existingCustomer.length === 0) {
      return NextResponse.json({ 
        error: 'Customer not found',
        code: "CUSTOMER_NOT_FOUND" 
      }, { status: 404 });
    }

    const deletedCustomer = await db.delete(customers)
      .where(eq(customers.id, parseInt(id)))
      .returning();

    if (deletedCustomer.length === 0) {
      return NextResponse.json({ 
        error: 'Customer not found',
        code: "CUSTOMER_NOT_FOUND" 
      }, { status: 404 });
    }

    return NextResponse.json({
      message: 'Customer deleted successfully',
      customer: deletedCustomer[0]
    });
  } catch (error) {
    console.error('DELETE error:', error);
    return NextResponse.json({ 
      error: 'Internal server error: ' + error 
    }, { status: 500 });
  }
}