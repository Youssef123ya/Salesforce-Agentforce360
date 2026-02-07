// Alternative to Postman: Use this Anonymous Apex to ingest telemetry data
// Run this in Developer Console if you're having issues with Postman

// First, get an Asset ID from your org
List<Asset> assets = [SELECT Id, Name FROM Asset LIMIT 1];
if (assets.isEmpty()) {
    System.debug('No Assets found! Please create an Asset first.');
} else {
    String assetId = assets[0].Id;
    System.debug('Using Asset ID: ' + assetId);
    System.debug('Asset Name: ' + assets[0].Name);
    
    // Generate unique event IDs using UUID format
    String eventId1 = generateUUID();
    String eventId2 = generateUUID();
    String eventId3 = generateUUID();
    
    System.debug('Event IDs generated:');
    System.debug('Event 1: ' + eventId1);
    System.debug('Event 2: ' + eventId2);
    System.debug('Event 3: ' + eventId3);
    
    // Sample telemetry payloads for Postman
    System.debug('\n=== COPY THESE PAYLOADS FOR POSTMAN ===\n');
    
    System.debug('Payload 1 (Normal Temperature):');
    System.debug('{');
    System.debug('    "data": [');
    System.debug('        {');
    System.debug('            "event_id": "' + eventId1 + '",');
    System.debug('            "asset_salesforce_id": "' + assetId + '",');
    System.debug('            "engine_temp": 185,');
    System.debug('            "fuel_consumption": 10.2,');
    System.debug('            "vibration_level": 0.25,');
    System.debug('            "hydraulic_pressure": 1100,');
    System.debug('            "timestamp": "' + Datetime.now().addHours(-2).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '"');
    System.debug('        }');
    System.debug('    ]');
    System.debug('}');
    
    System.debug('\nPayload 2 (Elevated Temperature):');
    System.debug('{');
    System.debug('    "data": [');
    System.debug('        {');
    System.debug('            "event_id": "' + eventId2 + '",');
    System.debug('            "asset_salesforce_id": "' + assetId + '",');
    System.debug('            "engine_temp": 222,');
    System.debug('            "fuel_consumption": 12.5,');
    System.debug('            "vibration_level": 0.35,');
    System.debug('            "hydraulic_pressure": 1200,');
    System.debug('            "timestamp": "' + Datetime.now().addHours(-1).format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '"');
    System.debug('        }');
    System.debug('    ]');
    System.debug('}');
    
    System.debug('\nPayload 3 (High Temperature - Critical):');
    System.debug('{');
    System.debug('    "data": [');
    System.debug('        {');
    System.debug('            "event_id": "' + eventId3 + '",');
    System.debug('            "asset_salesforce_id": "' + assetId + '",');
    System.debug('            "engine_temp": 280,');
    System.debug('            "fuel_consumption": 15.8,');
    System.debug('            "vibration_level": 0.55,');
    System.debug('            "hydraulic_pressure": 1450,');
    System.debug('            "timestamp": "' + Datetime.now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '"');
    System.debug('        }');
    System.debug('    ]');
    System.debug('}');
}

// Helper method to generate UUID
private static String generateUUID() {
    Blob b = Crypto.generateAesKey(128);
    String h = EncodingUtil.convertToHex(b);
    return h.substring(0,8) + '-' + h.substring(8,12) + '-4' + 
           h.substring(13,16) + '-' + h.substring(16,20) + '-' + h.substring(20,32);
}
