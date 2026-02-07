# Challenge 6 - Data 360: Complete Step-by-Step Guide

## Overview
This challenge involves setting up Salesforce Data Cloud to ingest IoT telemetry data from manufacturing assets.

---

## Prerequisites
- Access to Salesforce org with Data Cloud enabled
- Postman installed (or use the Screen Flow alternative)
- The `manufacturing_telemetry_connector.yaml` file from this repo

---

## Part 1: Create the Ingestion API Connector

### Step 1.1: Navigate to Data Cloud Setup
1. Click the **Gear icon** (⚙️) in the top right
2. Click **Data Cloud Setup**
3. Scroll down to find **Ingestion API**
4. Click on it

### Step 1.2: Create New Connector
1. Click **New** to create a new connector
2. Enter the name: `AssetTelemetry`
3. In the **Schema** section, click **Upload Files**
4. Select `manufacturing_telemetry_connector.yaml` from your repo
5. Review the schema:
   - Object Name: `AssetTelemetry`
   - Fields: `event_id`, `asset_salesforce_id`, `engine_temp`, `fuel_consumption`, `vibration_level`, `hydraulic_pressure`, `timestamp`
6. Click **Save**

---

## Part 2: Create and Deploy the Data Stream

### Step 2.1: Create New Data Stream
1. Click the **Data Streams** tab
2. Click **New**
3. Select **Ingestion API** and click **Next**
4. Select **AssetTelemetry** and click **Next**

### Step 2.2: Configure Data Stream
| Field | Value |
|-------|-------|
| **Category** | Engagement |
| **Primary Key** | event_id |
| **Event Time Field** | timestamp |

5. Click **Deploy**

---

## Part 3: Ingest Data Using Postman

### Step 3.1: Set Up Postman Collection
1. Sign up/login to [Postman](https://www.postman.com/)
2. Search for **Salesforce Data 360 APIs**
3. Click **Fork** to add it to your workspace

### Step 3.2: Configure Variables
1. Click **Salesforce Data 360 APIs** folder
2. Select the **Variables** tab
3. Replace `clientId` value with:
   ```
   3MVG98_Psg5cppyYCmk1gZNC25pO_gyWgNJyUvJ.jS8sItGSx0VJe7DrPxbYD6GbORamP76J0dYuyWBJZby5g
   ```

### Step 3.3: Authenticate
1. Select the **Authorization** tab
2. Scroll down and click **Get New Access Token**
3. In the pop-up, verify you're authenticating the correct org
4. Click **Allow** then **Proceed**
5. Click **Use Token**
6. Click **Auth** folder → **Complete Postman Authentication** → **Send**

### Step 3.4: Get Your Asset ID
Run this SOQL in Developer Console or VS Code:
```sql
SELECT Id, Name, Status FROM Asset LIMIT 10
```
Copy one of the Asset IDs (starts with `02i`)

### Step 3.5: Send Telemetry Data
1. Navigate to **Ingestion API** → **Streaming** → **Insert Records**
2. Set endpoint: `/api/v1/ingest/sources/AssetTelemetry/AssetTelemetry/`
3. Use this body template (replace values):

```json
{
    "data": [
        {
            "event_id": "11eff6a9-863a-420a-82fd-f3ec565a27f3",
            "asset_salesforce_id": "02iXXXXXXXXXXXXXXX",
            "engine_temp": 222,
            "fuel_consumption": 12.5,
            "vibration_level": 0.35,
            "hydraulic_pressure": 1200,
            "timestamp": "2026-01-23T09:00:00.000Z"
        }
    ]
}
```

### Step 3.6: Send Multiple Requests
Send several requests with different values:

**Request 1 - Normal:**
- `event_id`: Generate new UUID
- `engine_temp`: 185
- `timestamp`: 2026-01-23T08:00:00.000Z

**Request 2 - Elevated:**
- `event_id`: Generate new UUID
- `engine_temp`: 222
- `timestamp`: 2026-01-23T09:00:00.000Z

**Request 3 - Critical:**
- `event_id`: Generate new UUID
- `engine_temp`: 280
- `timestamp`: 2026-01-23T10:00:00.000Z

> **Tip:** Use [UUID Generator](https://www.uuidgenerator.net/) for unique event IDs

---

## Part 4: Alternative - Screen Flow (If Postman Fails)

If you're having issues with Postman, create a Screen Flow:

1. Go to **Setup** → **Flows** → **New Flow**
2. Select **Screen Flow**
3. Add a **Screen** element with these input fields:
   - `event_id` (Text)
   - `asset_salesforce_id` (Text)
   - `engine_temp` (Number)
   - `fuel_consumption` (Number)
   - `vibration_level` (Number)
   - `hydraulic_pressure` (Number)
   - `timestamp` (DateTime)
4. Add an **Action** element
5. Search for "ingest" in actions
6. Select the action corresponding to your **AssetTelemetry** Ingestion API connector
7. Map the screen inputs to the action inputs
8. Save and Activate the flow
9. Run the flow to insert records

---

## Part 5: Verify Data Ingestion

1. Wait **5-10 minutes** for data processing
2. Go to **Data Cloud** app
3. Click **Data Explorer** tab
4. Search for **AssetTelemetry** DLO
5. Verify your records appear

---

## Part 6: Create Asset Data Stream (CRM Connector)

### Step 6.1: Open Data Cloud
1. Click App Launcher (9 dots)
2. Search and open **Data Cloud**

### Step 6.2: Create CRM Data Stream
1. Click **Data Streams** tab
2. Click **New**
3. Under **Connected Sources**, select **Salesforce CRM**
4. Click **Next**

### Step 6.3: Select Asset Object
1. Click **View Objects**
2. Search for **Asset**
3. Select the **Asset** object
4. Set **Object Category**: `Other`
5. Click **Deploy**

---

## Troubleshooting

### Issue: 401 Unauthorized in Postman
- Re-authenticate using **Get New Access Token**
- Ensure you're using the correct clientId

### Issue: Records not appearing in Data Explorer
- Wait 10-15 minutes (Data Cloud has processing delay)
- Verify Data Stream is deployed and active
- Check the event_id is unique for each request

### Issue: Invalid Asset ID
- Run the SOQL query to get valid Asset IDs
- Asset IDs start with `02i`

---

## Sample Telemetry Values Reference

| Metric | Normal | Warning | Critical |
|--------|--------|---------|----------|
| engine_temp | 150-200 | 200-250 | 250+ |
| fuel_consumption | 8-12 | 12-15 | 15+ |
| vibration_level | 0.1-0.3 | 0.3-0.5 | 0.5+ |
| hydraulic_pressure | 1000-1200 | 1200-1400 | 1400+ |
