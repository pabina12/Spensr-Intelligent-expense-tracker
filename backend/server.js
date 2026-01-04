require("dotenv").config();
const express = require("express");
const cors = require("cors");
const connectDB = require("./config/db");

const authRoutes = require("./routes/auth.routes");

const app = express();
app.use(cors());
app.use(express.json());

app.use("/api/auth", authRoutes);

connectDB()
  .then(() => {
    app.listen(process.env.PORT || 5000, () =>
      console.log("Server running")
    );
  })
  .catch((e) => console.error(e));
