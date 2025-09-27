import { db } from '@/db';
import { suppliers } from '@/db/schema';

async function main() {
    const sampleSuppliers = [
        {
            name: 'Apple Inc.',
            contact: 'Email: supply@apple.com | Phone: +1-408-996-1010 | Address: 1 Apple Park Way, Cupertino, CA 95014, USA',
            createdAt: new Date('2024-08-15').toISOString(),
            updatedAt: new Date('2024-08-15').toISOString(),
        },
        {
            name: 'Samsung Electronics',
            contact: 'Email: procurement@samsung.com | Phone: +82-2-2255-0114 | Address: 129 Samsung-ro, Yeongtong-gu, Suwon-si, Gyeonggi-do, South Korea',
            createdAt: new Date('2024-09-02').toISOString(),
            updatedAt: new Date('2024-09-02').toISOString(),
        },
        {
            name: 'Microsoft Corporation',
            contact: 'Email: vendors@microsoft.com | Phone: +1-425-882-8080 | Address: 1 Microsoft Way, Redmond, WA 98052, USA',
            createdAt: new Date('2024-09-18').toISOString(),
            updatedAt: new Date('2024-09-18').toISOString(),
        },
        {
            name: 'Intel Corporation',
            contact: 'Email: suppliers@intel.com | Phone: +1-408-765-8080 | Address: 2200 Mission College Blvd, Santa Clara, CA 95054, USA',
            createdAt: new Date('2024-10-05').toISOString(),
            updatedAt: new Date('2024-10-05').toISOString(),
        },
        {
            name: 'NVIDIA Corporation',
            contact: 'Email: purchasing@nvidia.com | Phone: +1-408-486-2000 | Address: 2788 San Tomas Expressway, Santa Clara, CA 95051, USA',
            createdAt: new Date('2024-10-22').toISOString(),
            updatedAt: new Date('2024-10-22').toISOString(),
        }
    ];

    await db.insert(suppliers).values(sampleSuppliers);
    
    console.log('✅ Suppliers seeder completed successfully');
}

main().catch((error) => {
    console.error('❌ Seeder failed:', error);
});