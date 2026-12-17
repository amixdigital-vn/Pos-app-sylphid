import { supabase } from './src/lib/supabase';

async function checkDb() {
  console.log('Checking orders table...');
  const { data, error } = await supabase.from('orders').select('*').limit(5);
  if (error) {
    console.error('Error fetching orders:', error);
  } else {
    console.log('Sample orders:', data);
  }
}

checkDb();
