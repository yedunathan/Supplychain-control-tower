# Supply Chain Control Tower

Real-time inventory management and supply chain tracking application.

## Project Structure

```
real-time-inventory-mobile/
├── backend/                    # FastAPI backend
├── supply_chain_tracker/       # Flutter frontend
├── deployment/                 # Databricks deployment package
├── deployment.sh               # Deployment automation script
└── test_stream.html            # SSE streaming test page
```

## Backend (FastAPI)

**Location:** `backend/`

### Key Files
- `main.py` - Main FastAPI application with all endpoints
- `metrics.yaml` - Executive dashboard configuration and metrics
- `requirements.txt` - Python dependencies
- `.env` - Environment variables (not in git)

### Technology Stack
- **FastAPI** - REST API framework
- **Databricks SQL Connector** - Data access layer
- **OpenAI SDK** - For Databricks chat endpoint (AI features)
- **Pandas** - Data processing
- **Pydantic** - Request/response validation
- **OSRM** - Route calculations via external API

### API Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/api/inventory` | GET | Get inventory items with optional filters |
| `/api/inventory/summary` | GET | Get status summary counts |
| `/api/products` | GET | List unique products (cached 5 min) |
| `/api/statuses` | GET | List status categories |
| `/api/batches` | GET | List batch IDs with products (cached 5 min) |
| `/api/batch/{batch_id}` | GET | Get events for specific batch |
| `/api/route` | GET | Get OSRM route between coordinates |
| `/api/dashboard/executive` | GET | Executive dashboard metrics |
| `/api/chat` | POST | Non-streaming chat with AI |
| `/api/chat/stream` | POST | Streaming chat with AI (SSE) |
| `/api/cache/clear` | POST | Clear server-side cache |

### Environment Variables
```
DATABRICKS_HOST=<workspace-url>
DATABRICKS_TOKEN=<access-token>
DATABRICKS_HTTP_PATH=<warehouse-http-path>
DATABRICKS_CATALOG=<catalog-name>
DATABRICKS_SCHEMA=<schema-name>
DATABRICKS_CHAT_ENDPOINT=<chat-model-endpoint>
DATABRICKS_CHAT_MODEL=<model-name>
```

### Running Locally
```bash
cd backend
uv run uvicorn main:app --reload --port 8000
```

## Frontend (Flutter)

**Location:** `supply_chain_tracker/`

### Technology Stack
- **Flutter 3.9.2+** - Cross-platform framework
- **Riverpod** - State management
- **shadcn_ui** - UI component library
- **flutter_map** - Interactive maps (OpenStreetMap)
- **fl_chart** - Charts and graphs
- **flutter_chat_ui** - Chat interface
- **gpt_markdown** - Markdown rendering in chat

### Architecture

```
lib/
├── main.dart                   # App entry point
├── models/                     # Data models
│   ├── inventory_item.dart
│   ├── batch_event.dart
│   └── status_summary.dart
├── providers/                  # Riverpod state providers
│   ├── theme_provider.dart
│   ├── inventory_provider.dart
│   ├── batch_provider.dart
│   └── dashboard_provider.dart
├── screens/                    # UI screens
│   ├── landing_page.dart       # Animated landing page
│   ├── main_screen.dart        # Tab navigation container
│   ├── executive_dashboard_screen.dart
│   ├── inventory_screen.dart   # Real-time Snapshot
│   ├── batch_tracking_screen.dart  # Shipment Tracking
│   └── planning_screen.dart    # AI Planning with chat
├── services/
│   └── api_service.dart        # HTTP client for backend
├── theme/
│   └── colors.dart
└── widgets/                    # Reusable UI components
    ├── floating_chat_widget.dart
    ├── border_beam.dart
    ├── background_ripples.dart
    └── ...
```

### Main Screens

1. **Executive Dashboard** - KPIs, charts, supplier performance, risk analysis
2. **Real-time Snapshot** - Interactive map with inventory locations and filters
3. **Shipment Tracking** - Batch tracking with route visualization and timeline
4. **Planning** - AI-powered planning with streaming chat interface

### API Base URL Logic
- **Debug mode:** Uses `http://localhost:8000`
- **Release mode:** Uses same-origin (empty string)
- **Custom:** Override with `--dart-define=API_BASE_URL=http://your-server:port`

### Building
```bash
cd supply_chain_tracker
flutter pub get
flutter build web                    # Web build
flutter build web --release          # Production build
```

### Running in Development
```bash
cd supply_chain_tracker
flutter run -d chrome
```

## Deployment

**Location:** `deployment/`

### Structure
```
deployment/
├── app.yaml                    # Databricks Apps configuration
├── app.yaml.template           # Template for app.yaml
├── requirements.txt            # Python dependencies
├── backend/                    # Backend copy for deployment
│   ├── main.py
│   ├── requirements.txt
│   └── .env
└── frontend/                   # Flutter web build output
    ├── index.html
    ├── main.dart.js
    ├── flutter.js
    ├── assets/
    ├── canvaskit/
    └── icons/
```

### Deployment Process

1. Build Flutter web app:
   ```bash
   cd supply_chain_tracker
   flutter build web --release
   ```

2. Copy build to deployment:
   ```bash
   cp -r supply_chain_tracker/build/web/* deployment/frontend/
   ```

3. Update `deployment/backend/.env` with production credentials

4. Deploy to Databricks Apps (see `deployment/README.md`)

### File Size Limits
- Databricks Apps has a 10MB file size limit
- Largest file: `canvaskit/canvaskit.wasm` (~6.7MB)

## Database Tables

The app connects to Databricks SQL with these tables:

- `inventory_realtime_v1` - Current inventory state with locations
- `batch_events_v1` - Batch tracking event history

## Development Workflow

1. Start backend: `cd backend && uv run uvicorn main:app --reload`
2. Start frontend: `cd supply_chain_tracker && flutter run -d chrome`
3. Backend serves API on `http://localhost:8000`
4. Flutter dev server connects to backend automatically

## Git Configuration

Commits should use: `datasciencemonkey@gmail.com`

## Light mode colors and styling rules:
Use Oat Light as the background and Navy as the preferred text color.  Use other colors to draw attention to elements:
Maroon, Lava & Yellow - alerts, warnings or negative things
Green - positive things
Blue - neutral things

Use the color references below for all light mode colors

## Primary Colors - Light mode only

| Name | Hex | RGB | CMYK |
|------|-----|-----|------|
| Lava 600 - Primary | #FF3621 | rgb(255,54,33) | C0, M91, Y93, K0 |
| Lava 500 | #FF5F46 | rgb(255,95,70) | C0, M78, Y73, K0 |
| Navy 800 - Primary | #1B3139 | rgb(27,49,57) | C86, M65, Y57, K56 |
| Navy 900 | #0B2026 | rgb(11,32,38) | — |

## Neutral Colors - Light mode only

| Name | Hex | RGB | CMYK |
|------|-----|-----|------|
| Oat Light | #F9F7F4 | rgb(249,247,244) | C1, M2, Y2, K0 |
| Oat Medium | #EEEDE9 | rgb(238,237,233) | C6, M4, Y6, K0 |

## Secondary Colors

| Name | Hex | RGB | CMYK |
|------|-----|-----|------|
| Maroon 600 | #98102A | rgb(152,16,42) | C0, M89, Y72, K40 |
| Yellow 600 | #FFAB00 | rgb(255,171,0) | C0, M33, Y100, K0 |
| Green 600 | #00A972 | rgb(0,169,114) | C100, M0, Y33, K34 |
| Blue 600 | #2272B4 | rgb(34,114,180) | C81, M37, Y0, K29 |


Deployment rules:
Always follow the following rules before you prepare the code to be deployed to databricks apps.

1. Clear the existing build files in supply_chain_tracker/build
2. Build for web. This would be the required front end files. Example: `flutter build web --release`
3. Copy the build folder into deployment directory. Specifically into deployment/frontend. If there's existing frontend directory inside that directory, remove it before copying over.
4. Move the files in the backend folder into deployment/backend
5. Move the requirements.txt from deployment/backend to deployment/. This is because Databricks apps requires the requirements to be here.
6. Ensure that the main.py in deployment/backend has the correct build path. This is important. For e.g. `FLUTTER_BUILD_PATH = Path(__file__).parent.parent / "frontend"`. This is a super important step to mount the app into the route of the app.
7. Finally, check if all the variables in .env file have appropriate references in deployment/app.yaml which is used by databricks apps

After doing all this, report back to the user the status of deployment readiness.
