# Zathang Store Manager

A Flutter-based store management application with Supabase backend integration for inventory tracking, sales management, and customer data handling.

## 🚀 Features

- **Inventory Management**: Track products, quantities, and stock levels
- **Sales Management**: Process sales transactions and generate reports
- **Customer Management**: Maintain customer database and purchase history
- **Real-time Sync**: Powered by Supabase for real-time data synchronization
- **Cross-platform**: Built with Flutter for Android, iOS, and Web

## 📋 Prerequisites

Before setting up this project, ensure you have the following installed:

- **Flutter SDK** (>=3.10.0)
- **Dart SDK** (>=3.0.0)
- **Android Studio** or **VS Code** with Flutter extensions
- **Git**
- **Supabase Account** (for backend services)

## 🛠️ Flutter Development Setup

### 1. Install Flutter

#### Windows:
```bash
# Download Flutter SDK from https://flutter.dev/docs/get-started/install/windows
# Extract to C:\flutter
# Add C:\flutter\bin to your PATH environment variable
```

#### macOS:
```bash
# Using Homebrew
brew install flutter

# Or download from https://flutter.dev/docs/get-started/install/macos
```

#### Linux:
```bash
# Download Flutter SDK
wget https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.16.0-stable.tar.xz
tar xf flutter_linux_3.16.0-stable.tar.xz

# Add to PATH
export PATH="$PATH:`pwd`/flutter/bin"
```

### 2. Verify Flutter Installation
```bash
flutter doctor
```

### 3. Install Dependencies
```bash
flutter pub get
```

## 🗄️ Supabase Setup

### 1. Create Supabase Project

1. Go to [Supabase](https://supabase.com)
2. Sign up/Sign in to your account
3. Click "New Project"
4. Fill in your project details:
   - **Name**: `zathang-store-manager`
   - **Database Password**: Choose a secure password
   - **Region**: Select closest to your users
5. Click "Create new project"

### 2. Get Supabase Credentials

Once your project is created:

1. Go to **Settings** → **API**
2. Copy the following:
   - **Project URL** (anon key)
   - **Project API Key** (anon, public)
   - **Service Role Key** (for admin operations)

### 3. Configure Environment Variables

Create a `.env` file in the project root:

```env
SUPABASE_URL=your_supabase_project_url
SUPABASE_ANON_KEY=your_supabase_anon_key
SUPABASE_SERVICE_KEY=your_supabase_service_role_key
```

### 4. Database Schema Setup

Run the following SQL commands in Supabase SQL Editor:

```sql
-- Enable Row Level Security
ALTER TABLE IF EXISTS public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.sales ENABLE ROW LEVEL SECURITY;

-- Products table
CREATE TABLE public.products (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  price DECIMAL(10,2) NOT NULL,
  stock_quantity INTEGER DEFAULT 0,
  category VARCHAR(100),
  sku VARCHAR(100) UNIQUE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Customers table
CREATE TABLE public.customers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  email VARCHAR(255) UNIQUE,
  phone VARCHAR(20),
  address TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Sales table
CREATE TABLE public.sales (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  customer_id UUID REFERENCES public.customers(id),
  total_amount DECIMAL(10,2) NOT NULL,
  payment_method VARCHAR(50),
  status VARCHAR(20) DEFAULT 'completed',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Sale items table
CREATE TABLE public.sale_items (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  sale_id UUID REFERENCES public.sales(id) ON DELETE CASCADE,
  product_id UUID REFERENCES public.products(id),
  quantity INTEGER NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  subtotal DECIMAL(10,2) NOT NULL
);

-- Triggers for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_customers_updated_at BEFORE UPDATE ON public.customers FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

## 📱 Project Setup Instructions

### 1. Clone the Repository
```bash
git clone https://github.com/Zathang24/zathang-store-manager.git
cd zathang-store-manager
```

### 2. Install Flutter Dependencies
```bash
flutter pub get
```

### 3. Add Required Dependencies

Add these to your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.0.0
  flutter_dotenv: ^5.1.0
  provider: ^6.0.5
  http: ^1.1.0
  shared_preferences: ^2.2.2
  intl: ^0.18.1
  uuid: ^4.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

### 4. Initialize Supabase in Your App

Create `lib/services/supabase_service.dart`:

```dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseService {
  static Future<void> initialize() async {
    await dotenv.load(fileName: ".env");
    
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL']!,
      anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
    );
  }
  
  static SupabaseClient get client => Supabase.instance.client;
}
```

### 5. Update `main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  // Initialize Supabase
  await SupabaseService.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zathang Store Manager',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Store Manager'),
    );
  }
}
```

## 🧪 Development with GitHub Codespaces

### 1. Create Codespace

1. Navigate to the repository on GitHub
2. Click the green **"Code"** button
3. Select **"Codespaces"** tab
4. Click **"Create codespace on main"

### 2. Codespace Configuration

Create `.devcontainer/devcontainer.json`:

```json
{
  "name": "Flutter Development",
  "image": "ghcr.io/cirruslabs/flutter:stable",
  "features": {
    "ghcr.io/devcontainers/features/github-cli:1": {},
    "ghcr.io/devcontainers/features/node:1": {}
  },
  "customizations": {
    "vscode": {
      "extensions": [
        "dart-code.flutter",
        "dart-code.dart-code",
        "ms-vscode.vscode-json"
      ]
    }
  },
  "postCreateCommand": "flutter pub get",
  "forwardPorts": [3000, 5000, 8080]
}
```

### 3. Running in Codespace

```bash
# Install dependencies
flutter pub get

# Run on web (since mobile emulators aren't available in Codespaces)
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000
```

## 🏃‍♂️ Running the Application

### Development Mode
```bash
# Run on connected device/emulator
flutter run

# Run on web
flutter run -d chrome

# Run with hot reload
flutter run --hot
```

### Production Build
```bash
# Build for Android
flutter build apk --release

# Build for iOS (macOS only)
flutter build ios --release

# Build for Web
flutter build web --release
```

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run integration tests
flutter drive --target=test_driver/app.dart
```

## 📚 Project Structure

```
lib/
├── main.dart
├── models/
│   ├── product.dart
│   ├── customer.dart
│   └── sale.dart
├── services/
│   ├── supabase_service.dart
│   ├── product_service.dart
│   ├── customer_service.dart
│   └── sales_service.dart
├── screens/
│   ├── home/
│   ├── products/
│   ├── customers/
│   └── sales/
├── widgets/
│   └── common/
└── utils/
    └── constants.dart
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Commit changes: `git commit -m 'Add new feature'`
4. Push to branch: `git push origin feature/new-feature`
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📞 Support

For support and questions:
- Create an [Issue](https://github.com/Zathang24/zathang-store-manager/issues)
- Contact: [your-email@example.com]

## 🔗 Useful Links

- [Flutter Documentation](https://docs.flutter.dev/)
- [Supabase Documentation](https://supabase.com/docs)
- [Dart Language Tour](https://dart.dev/guides/language/language-tour)
- [Flutter Cookbook](https://docs.flutter.dev/cookbook)
