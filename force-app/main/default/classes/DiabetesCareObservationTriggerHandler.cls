public class DiabetesCareObservationTriggerHandler {
    
    public static void handleAfterInsert(List<CareObservation> newObservations) {
        processObservations(newObservations);
    }
    
    public static void handleAfterUpdate(List<CareObservation> newObservations) {
        processObservations(newObservations);
    }
    
    private static void processObservations(List<CareObservation> newObservations) {
        // Get thresholds from Custom Metadata (cached automatically)
        Diabetes_Threshold__mdt thresholds = [SELECT Target_Percentage__c, Warning_Percentage__c, Critical_Percentage__c
                                              FROM Diabetes_Threshold__mdt
                                              WHERE DeveloperName = 'Standard_Diabetes_Thresholds'
                                              LIMIT 1];

        List<Task> tasksToCreate = new List<Task>();
        Set<Id> observationIds = new Set<Id>();
        Set<Id> codeIds = new Set<Id>();
        Map<Id, Decimal> observationHbA1cMap = new Map<Id, Decimal>();

        // First pass: collect Code IDs to query
        for(CareObservation obs : newObservations) {
            if(obs.CodeId != null) {
                codeIds.add(obs.CodeId);
            }
        }

        // Query CodeSet records to get code names
        Map<Id, CodeSet> codeMap = new Map<Id, CodeSet>(
            [SELECT Id, Name FROM CodeSet WHERE Id IN :codeIds]
        );

        // Second pass: collect observation IDs and HbA1c values for bulk processing
        for(CareObservation obs : newObservations) {
            CodeSet code = codeMap.get(obs.CodeId);
            String codeName = code != null ? code.Name : null;

            System.debug('Code Name: ' + codeName);
            // Only process finalized HbA1c observations with valid data
            // Use metadata threshold instead of hardcoded 8.0
            // Use equalsIgnoreCase for case-insensitive status comparison
            if(codeName == 'HbA1c' &&
               obs.ObservationStatus != null &&
               obs.ObservationStatus.equalsIgnoreCase('final') &&
               obs.ObservedValueType == 'Quantity' &&
               obs.ObservedValueNumerator != null &&
               obs.ObservedValueNumerator >= thresholds.Warning_Percentage__c && // Dynamic threshold!
               obs.ObservedSubjectId != null) {

                observationIds.add(obs.Id);
                observationHbA1cMap.put(obs.Id, obs.ObservedValueNumerator);
            }
        }

        if(!observationIds.isEmpty()) {
            // FIX Bug 1: Query existing tasks OUTSIDE the loop for bulk processing
            Map<Id, List<Task>> existingTasksByObservation = new Map<Id, List<Task>>();
            for(Task t : [SELECT Id, WhatId FROM Task
                         WHERE WhatId IN :observationIds
                         AND Subject LIKE '%HbA1c Follow-up%'
                         AND Status != 'Completed'
                         AND CreatedDate = LAST_N_DAYS:30]) {
                if(!existingTasksByObservation.containsKey(t.WhatId)) {
                    existingTasksByObservation.put(t.WhatId, new List<Task>());
                }
                existingTasksByObservation.get(t.WhatId).add(t);
            }

            for(Id observationId : observationIds) {
                // Check if tasks already exist for this observation
                List<Task> existingTasks = existingTasksByObservation.get(observationId);

                if(existingTasks == null || existingTasks.isEmpty()) {
                    Decimal hba1cValue = observationHbA1cMap.get(observationId);

                    Task followUpTask = new Task();
                    followUpTask.Subject = 'HbA1c Follow-up Required - ' + Date.today().format();
                    followUpTask.WhatId = observationId; // Task linked to CareObservation record
                    // FIX Bug 2: Add required ActivityDate field
                    followUpTask.ActivityDate = Date.today().addDays(7);

                    // Use metadata thresholds for priority and due dates
                    if(hba1cValue != null && hba1cValue >= thresholds.Critical_Percentage__c) {
                        followUpTask.Priority = 'High';
                        followUpTask.ActivityDate = Date.today().addDays(1); // Critical: follow up within 1 day
                    } else if(hba1cValue != null && hba1cValue >= thresholds.Warning_Percentage__c) {
                        followUpTask.Priority = 'Normal';
                        followUpTask.ActivityDate = Date.today().addDays(3); // Warning: follow up within 3 days
                    } else {
                        followUpTask.Priority = 'Low';
                    }

                    followUpTask.Status = 'Not Started';
                    followUpTask.Type = 'Call';

                    // FIX Bug 3: Add null check on hba1cValue in string concatenation
                    String hba1cDisplay = hba1cValue != null ? String.valueOf(hba1cValue) : 'N/A';
                    followUpTask.Description = 'Patient has new HbA1c level of ' +
                                             hba1cDisplay + '%. Schedule follow-up appointment to review ' +
                                             'diabetes management plan and medication adherence. ' +
                                             'Thresholds: Target <' + thresholds.Target_Percentage__c +
                                             '%, Warning ≥' + thresholds.Warning_Percentage__c +
                                             '%, Critical ≥' + thresholds.Critical_Percentage__c + '%.';

                    // FIX Bug 4: Add to collection instead of DML inside loop
                    tasksToCreate.add(followUpTask);
                }
            }

            // Bulk insert all tasks outside the loop
            if(!tasksToCreate.isEmpty()) {
                insert tasksToCreate;
            }
        }
    }
}

