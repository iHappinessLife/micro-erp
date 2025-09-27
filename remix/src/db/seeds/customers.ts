import { db } from '@/db';
import { customers } from '@/db/schema';

async function main() {
    const sampleCustomers = [
        {
            name: 'Sarah Mitchell',
            contact: 'sarah.mitchell@gmail.com',
            createdAt: new Date('2024-01-15').toISOString(),
            updatedAt: new Date('2024-01-15').toISOString(),
        },
        {
            name: 'Green Valley Coffee Shop',
            contact: '(555) 234-5678',
            createdAt: new Date('2024-01-20').toISOString(),
            updatedAt: new Date('2024-01-20').toISOString(),
        },
        {
            name: 'TechCorp Solutions Inc.',
            contact: 'procurement@techcorp.com',
            createdAt: new Date('2024-02-01').toISOString(),
            updatedAt: new Date('2024-02-01').toISOString(),
        }
    ];

    await db.insert(customers).values(sampleCustomers);
    
    console.log('✅ Customers seeder completed successfully');
}

main().catch((error) => {
    console.error('❌ Seeder failed:', error);
});