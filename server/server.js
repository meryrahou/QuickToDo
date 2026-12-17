const express = require("express");
const cors = require("cors");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const sqlite3 = require("sqlite3").verbose();
const { v4: uuidv4 } = require("uuid");

const app = express();
const PORT = process.env.PORT || 3000;
const JWT_SECRET =
  process.env.JWT_SECRET ||
  "your-secret-key-change-this-" + Math.random().toString(36);

// Middleware
app.use(cors());
app.use(express.json());

// Initialize SQLite database
const db = new sqlite3.Database("quicktodo.db");

// Create tables
db.serialize(() => {
  db.run(`CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    password TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  )`);

  db.run(`CREATE TABLE IF NOT EXISTS tasks (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    title TEXT NOT NULL,
    is_completed BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users (id)
  )`);
});

// Auth middleware
const authenticateToken = (req, res, next) => {
  const authHeader = req.headers["authorization"];
  const token = authHeader && authHeader.split(" ")[1];

  if (!token) {
    return res
      .status(401)
      .json({ success: false, message: "Access token required" });
  }

  jwt.verify(token, JWT_SECRET, (err, user) => {
    if (err) {
      return res.status(403).json({ success: false, message: "Invalid token" });
    }
    req.user = user;
    next();
  });
};

// Routes
app.post("/api/auth/register", async (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res
      .status(400)
      .json({ success: false, message: "Username and password required" });
  }

  try {
    const hashedPassword = await bcrypt.hash(password, 10);
    const userId = uuidv4();

    db.run(
      "INSERT INTO users (id, username, password) VALUES (?, ?, ?)",
      [userId, username, hashedPassword],
      function (err) {
        if (err) {
          if (err.message.includes("UNIQUE constraint failed")) {
            return res
              .status(400)
              .json({ success: false, message: "Username already exists" });
          }
          return res
            .status(500)
            .json({ success: false, message: "Server error" });
        }

        const token = jwt.sign({ id: userId, username }, JWT_SECRET);
        res.json({
          success: true,
          data: {
            id: userId,
            username,
            token,
          },
        });
      }
    );
  } catch (error) {
    res.status(500).json({ success: false, message: "Server error" });
  }
});

app.post("/api/auth/login", (req, res) => {
  const { username, password } = req.body;

  if (!username || !password) {
    return res
      .status(400)
      .json({ success: false, message: "Username and password required" });
  }

  db.get(
    "SELECT * FROM users WHERE username = ?",
    [username],
    async (err, user) => {
      if (err) {
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      if (!user) {
        return res
          .status(400)
          .json({ success: false, message: "Invalid credentials" });
      }

      try {
        const validPassword = await bcrypt.compare(password, user.password);
        if (!validPassword) {
          return res
            .status(400)
            .json({ success: false, message: "Invalid credentials" });
        }

        const token = jwt.sign(
          { id: user.id, username: user.username },
          JWT_SECRET
        );
        res.json({
          success: true,
          data: {
            id: user.id,
            username: user.username,
            token,
          },
        });
      } catch (error) {
        res.status(500).json({ success: false, message: "Server error" });
      }
    }
  );
});

// Task routes
app.get("/api/tasks", authenticateToken, (req, res) => {
  db.all(
    "SELECT * FROM tasks WHERE user_id = ? ORDER BY created_at DESC",
    [req.user.id],
    (err, tasks) => {
      if (err) {
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      const formattedTasks = tasks.map((task) => ({
        id: task.id,
        title: task.title,
        isCompleted: Boolean(task.is_completed),
        createdAt: task.created_at,
        serverID: task.id,
      }));

      res.json({ success: true, data: formattedTasks });
    }
  );
});

app.post("/api/tasks", authenticateToken, (req, res) => {
  const { title, isCompleted = false, id } = req.body;
  const taskId = id || uuidv4();

  if (!title) {
    return res.status(400).json({ success: false, message: "Title required" });
  }

  db.run(
    "INSERT INTO tasks (id, user_id, title, is_completed) VALUES (?, ?, ?, ?)",
    [taskId, req.user.id, title, isCompleted],
    function (err) {
      if (err) {
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      res.json({
        success: true,
        data: {
          id: taskId,
          title,
          isCompleted,
          serverID: taskId,
        },
      });
    }
  );
});

app.put("/api/tasks/:id", authenticateToken, (req, res) => {
  const { title, isCompleted } = req.body;
  const taskId = req.params.id;

  db.run(
    "UPDATE tasks SET title = ?, is_completed = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ? AND user_id = ?",
    [title, isCompleted, taskId, req.user.id],
    function (err) {
      if (err) {
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      if (this.changes === 0) {
        return res
          .status(404)
          .json({ success: false, message: "Task not found" });
      }

      res.json({ success: true, message: "Task updated" });
    }
  );
});

app.delete("/api/tasks/:id", authenticateToken, (req, res) => {
  const taskId = req.params.id;

  db.run(
    "DELETE FROM tasks WHERE id = ? AND user_id = ?",
    [taskId, req.user.id],
    function (err) {
      if (err) {
        return res
          .status(500)
          .json({ success: false, message: "Server error" });
      }

      if (this.changes === 0) {
        return res
          .status(404)
          .json({ success: false, message: "Task not found" });
      }

      res.json({ success: true, message: "Task deleted" });
    }
  );
});

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
