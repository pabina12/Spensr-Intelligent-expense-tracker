require('dotenv').config();
const express = require('express');
const cors = require('cors');
const connectDB = require('./config/db');

// Import Routes
const authRoutes = require('./routes/auth.routes');
const transactionRoutes = require('./routes/transaction.routes');

const app = express();

// --- 1. Middleware ---

// CORS is essential for Flutter apps to talk to the backend
app.use(cors()); 

// Support JSON-encoded bodies (Standard for Flutter http.post)
app.use(express.json()); 

// Support URL-encoded bodies
app.use(express.urlencoded({ extended: true }));

// --- 2. Routes ---

// Based on your new setup:
// These routes will likely be accessed as /api/auth/...
app.use('/api/auth', authRoutes);

// If transaction.routes.js defines router.get('/transactions'), 
// the path will be /api/transactions
app.use('/api', transactionRoutes); 

// --- 3. Error Handling (Optional but Recommended) ---
app.use((req, res, next) => {
    console.log(`Incoming Request: ${req.method} ${req.url}`);
    next();
});

// --- 4. Database Connection & Server Startup ---
const PORT = process.env.PORT || 5000;

const startServer = async () => {
    try {
        // Connect to MongoDB
        await connectDB();
        console.log('✅ MongoDB Connected Successfully');

        // Start listening
        // Note: Using '0.0.0.0' allows connections from the local network (like Android Emulator)
        app.listen(PORT, '0.0.0.0', () => {
            console.log(`🚀 Server is running on http://localhost:${PORT}`);
            console.log(`📱 For Android Emulator, use: http://10.0.2.2:${PORT}/api`);
        });
    } catch (error) {
        console.error('❌ Database Connection Failed:', error.message);
        process.exit(1); // Exit process with failure
    }
};

startServer();