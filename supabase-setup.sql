-- Create customers table
CREATE TABLE customers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  phone TEXT NOT NULL,
  address TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create vehicles table
CREATE TABLE vehicles (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  customer_id UUID REFERENCES customers(id) ON DELETE CASCADE,
  make TEXT NOT NULL,
  model TEXT NOT NULL,
  year INTEGER NOT NULL,
  license_plate TEXT NOT NULL UNIQUE,
  vin TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create appointments table
CREATE TABLE appointments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  vehicle_id UUID REFERENCES vehicles(id) ON DELETE CASCADE,
  appointment_date DATE NOT NULL,
  service_type TEXT NOT NULL,
  description TEXT NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create job_cards table
CREATE TABLE job_cards (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  appointment_id UUID REFERENCES appointments(id) ON DELETE CASCADE,
  assigned_to UUID REFERENCES auth.users(id),
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'in-progress', 'done')),
  notes TEXT,
  estimated_cost DECIMAL(10, 2) NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create invoices table
CREATE TABLE invoices (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  job_card_id UUID REFERENCES job_cards(id) ON DELETE CASCADE,
  total DECIMAL(10, 2) NOT NULL,
  status TEXT DEFAULT 'unpaid' CHECK (status IN ('paid', 'unpaid')),
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE job_cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE invoices ENABLE ROW LEVEL SECURITY;

-- RLS Policies for customers
CREATE POLICY "Customers viewable by owner and reception"
  ON customers FOR SELECT
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

CREATE POLICY "Customers manageable by owner and reception"
  ON customers FOR ALL
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

-- RLS Policies for vehicles
CREATE POLICY "Vehicles viewable by owner and reception"
  ON vehicles FOR SELECT
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
    OR customer_id = auth.uid()
  );

CREATE POLICY "Vehicles manageable by owner and reception"
  ON vehicles FOR ALL
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

-- RLS Policies for appointments
CREATE POLICY "Appointments viewable by all authenticated users"
  ON appointments FOR SELECT
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception', 'worker')
    OR vehicle_id IN (
      SELECT id FROM vehicles WHERE customer_id = auth.uid()
    )
  );

CREATE POLICY "Appointments manageable by owner and reception"
  ON appointments FOR ALL
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

CREATE POLICY "Customers can create appointments"
  ON appointments FOR INSERT
  WITH CHECK (
    auth.jwt() ->> 'role' = 'customer'
    AND vehicle_id IN (
      SELECT id FROM vehicles WHERE customer_id = auth.uid()
    )
  );

-- RLS Policies for job_cards
CREATE POLICY "Job cards viewable by staff"
  ON job_cards FOR SELECT
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception', 'worker')
  );

CREATE POLICY "Job cards manageable by owner and reception"
  ON job_cards FOR ALL
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

CREATE POLICY "Workers can update their assigned job cards"
  ON job_cards FOR UPDATE
  USING (
    auth.jwt() ->> 'role' = 'worker'
    AND assigned_to = auth.uid()
  );

-- RLS Policies for invoices
CREATE POLICY "Invoices viewable by owner and reception"
  ON invoices FOR SELECT
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );

CREATE POLICY "Invoices manageable by owner and reception"
  ON invoices FOR ALL
  USING (
    auth.jwt() ->> 'role' IN ('owner', 'reception')
  );
