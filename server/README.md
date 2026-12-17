# QuickToDo Server

A simple REST API server for syncing QuickToDo tasks across devices.

## Setup

1. Install dependencies:
```bash
npm install
```

2. Start the server:
```bash
npm start
```

For development with auto-restart:
```bash
npm run dev
```

## Deployment

### Option 1: Railway (Recommended)
1. Push this server folder to a GitHub repo
2. Connect to Railway.app
3. Deploy automatically
4. Update the `baseURL` in your Swift app

### Option 2: Heroku
1. Install Heroku CLI
2. Create new app: `heroku create your-app-name`
3. Deploy: `git push heroku main`
4. Update the `baseURL` in your Swift app

### Option 3: DigitalOcean App Platform
1. Connect your GitHub repo
2. Select this server folder
3. Deploy
4. Update the `baseURL` in your Swift app

## Environment Variables

Set these in production:
- `JWT_SECRET`: A secure random string for JWT tokens
- `PORT`: Server port (usually set automatically by hosting provider)

## API Endpoints

- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login user
- `GET /api/tasks` - Get user's tasks
- `POST /api/tasks` - Create new task
- `PUT /api/tasks/:id` - Update task
- `DELETE /api/tasks/:id` - Delete task

## Database

Uses SQLite for simplicity. In production, consider upgrading to PostgreSQL.