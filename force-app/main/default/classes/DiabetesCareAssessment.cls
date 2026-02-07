/**
 * DiabetesCareAssessment - Apex class for Einstein Agent integration
 * 
 * Assesses diabetes care for patients based on their latest HbA1c laboratory values
 * and their enrollment status in diabetes care programs. This class is designed to be
 * invocable from Flow, Process Builder, Agentforce, or other automation tools.
 * 
 * Risk Categories (ADA Guidelines):
 * - Well Controlled: HbA1c < 7.0%
 * - Needs Attention: HbA1c >= 7.0% and < 9.0%
 * - High Risk/Urgent: HbA1c >= 9.0%
 * - No Data Available: No valid HbA1c observation found
 * 
 * @author Metro Health IT Team
 * @date 2025
 */
public with sharing class DiabetesCareAssessment {

    /**
     * Input wrapper class for the invocable method
     */
    public class AssessmentRequest {
        @InvocableVariable(label='Patient ID' description='The Salesforce ID of the patient/account to assess' required=true)
        public Id patientId;
        
        @InvocableVariable(label='Days Lookback' description='Number of days to look back for observations (optional)')
        public Integer daysLookback;
        
        // Default constructor
        public AssessmentRequest() {}
        
        // Parameterized constructor
        public AssessmentRequest(Id patientId, Integer daysLookback) {
            this.patientId = patientId;
            this.daysLookback = daysLookback;
        }
    }
    
    /**
     * Output wrapper class for the invocable method
     */
    public class AssessmentResult {
        @InvocableVariable(label='Patient ID' description='The Salesforce ID of the patient that was assessed')
        public Id patientId;
        
        @InvocableVariable(label='HbA1c Value' description='The latest HbA1c value found for the patient')
        public Decimal hba1cValue;
        
        @InvocableVariable(label='Risk Category' description='Categorized risk level based on HbA1c value')
        public String riskCategory;
        
        @InvocableVariable(label='Is In Diabetes Program' description='Indicates whether the patient is enrolled in an active Diabetes care program')
        public Boolean isInDiabetesProgram;
        
        @InvocableVariable(label='Error Message' description='Contains error message if processing failed for this patient')
        public String errorMessage;
        
        // Default constructor
        public AssessmentResult() {}
        
        // Parameterized constructor
        public AssessmentResult(Id patientId) {
            this.patientId = patientId;
        }
    }
    
    /**
     * Assesses patient diabetes care based on HbA1c values and program enrollment
     * 
     * @param requests List of AssessmentRequest containing patient IDs to assess
     * @return List of AssessmentResult with risk categorization and program enrollment status
     */
    @InvocableMethod(label='Assess Patient' description='Assesses patient diabetes care based on HbA1c values and program enrollment')
    public static List<AssessmentResult> assessPatient(List<AssessmentRequest> requests) {
        List<AssessmentResult> results = new List<AssessmentResult>();
        
        // Input validation
        if (requests == null || requests.isEmpty()) {
            return results;
        }
        
        // Extract patient IDs
        Set<Id> patientIds = new Set<Id>();
        Map<Id, AssessmentRequest> requestMap = new Map<Id, AssessmentRequest>();
        
        for (AssessmentRequest request : requests) {
            if (request.patientId != null) {
                patientIds.add(request.patientId);
                requestMap.put(request.patientId, request);
            }
        }
        
        if (patientIds.isEmpty()) {
            return results;
        }
        
        // Get HbA1c CodeSet ID
        Id hba1cCodeSetId = getHbA1cCodeSetId();
        
        if (hba1cCodeSetId == null) {
            // System-level error: HbA1c CodeSet not found
            for (Id patientId : patientIds) {
                AssessmentResult result = new AssessmentResult(patientId);
                result.errorMessage = 'HbA1c CodeSet not found in the system';
                results.add(result);
            }
            return results;
        }
        
        // Get latest HbA1c observations for each patient
        Map<Id, CareObservation> latestObservations = getLatestHbA1cObservations(patientIds, hba1cCodeSetId);
        
        // Check diabetes program enrollment
        Map<Id, Boolean> programEnrollment = checkActiveDiabetesPrograms(patientIds);
        
        // Process each patient
        for (Id patientId : patientIds) {
            AssessmentResult result = new AssessmentResult(patientId);
            
            try {
                // Get latest observation for this patient
                CareObservation observation = latestObservations.get(patientId);
                
                if (observation != null && observation.ObservedValueNumerator != null) {
                    result.hba1cValue = observation.ObservedValueNumerator;
                    
                    // Categorize risk based on HbA1c value (ADA Guidelines)
                    if (result.hba1cValue < 7.0) {
                        result.riskCategory = 'Well Controlled';
                    } else if (result.hba1cValue >= 7.0 && result.hba1cValue < 9.0) {
                        result.riskCategory = 'Needs Attention';
                    } else if (result.hba1cValue >= 9.0) {
                        result.riskCategory = 'High Risk/Urgent';
                    }
                } else {
                    result.riskCategory = 'No Data Available';
                }
                
                // Set program enrollment status
                result.isInDiabetesProgram = programEnrollment.get(patientId) != null ? 
                                             programEnrollment.get(patientId) : false;
                
            } catch (Exception e) {
                result.errorMessage = 'Error processing patient ' + patientId + ': ' + e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    /**
     * Retrieves the Salesforce ID of the CodeSet record named 'HbA1c'
     * 
     * @return Id of the HbA1c CodeSet, or null if not found
     */
    private static Id getHbA1cCodeSetId() {
        List<CodeSet> codeSets = [SELECT Id FROM CodeSet WHERE Name = 'HbA1c' LIMIT 1];
        return codeSets.isEmpty() ? null : codeSets[0].Id;
    }
    
    /**
     * Retrieves the most recent HbA1c observation for each patient
     * 
     * @param patientIds Set of patient/account IDs to query
     * @param hba1cCodeSetId The ID of the HbA1c CodeSet
     * @return Map of patient ID to their latest CareObservation
     */
    private static Map<Id, CareObservation> getLatestHbA1cObservations(Set<Id> patientIds, Id hba1cCodeSetId) {
        Map<Id, CareObservation> observationMap = new Map<Id, CareObservation>();
        
        if (patientIds.isEmpty() || hba1cCodeSetId == null) {
            return observationMap;
        }
        
        // Query observations ordered by date (most recent first)
        List<CareObservation> observations = [
            SELECT Id, ObservedSubjectId, ObservedValueNumerator, EffectiveDateTime
            FROM CareObservation
            WHERE CodeId = :hba1cCodeSetId
            AND ObservedSubjectId IN :patientIds
            AND (ObservationStatus = 'Final' OR ObservationStatus = 'final')
            AND ObservedValueType = 'Quantity'
            AND ObservedValueNumerator != null
            ORDER BY EffectiveDateTime DESC NULLS LAST
            LIMIT 1000
        ];
        
        // Map one observation per patient (first one is the latest due to ordering)
        for (CareObservation obs : observations) {
            if (!observationMap.containsKey(obs.ObservedSubjectId)) {
                observationMap.put(obs.ObservedSubjectId, obs);
            }
        }
        
        return observationMap;
    }
    
    /**
     * Determines which patients are enrolled in active Diabetes care programs
     * 
     * @param patientIds Set of patient/account IDs to check
     * @return Map of patient ID to enrollment status (true = enrolled, false = not enrolled)
     */
    private static Map<Id, Boolean> checkActiveDiabetesPrograms(Set<Id> patientIds) {
        Map<Id, Boolean> enrollmentMap = new Map<Id, Boolean>();
        
        if (patientIds.isEmpty()) {
            return enrollmentMap;
        }
        
        // Initialize all patients as not enrolled
        for (Id patientId : patientIds) {
            enrollmentMap.put(patientId, false);
        }
        
        // Query active diabetes program enrollments
        List<CareProgramEnrollee> enrollees = [
            SELECT Id, CareProgramId, AccountId, Status
            FROM CareProgramEnrollee
            WHERE AccountId IN :patientIds
            AND Status = 'Active'
            AND CareProgramId IN (SELECT Id FROM CareProgram WHERE Name LIKE '%Diabetes%')
        ];
        
        // Mark enrolled patients as true
        for (CareProgramEnrollee enrollee : enrollees) {
            enrollmentMap.put(enrollee.AccountId, true);
        }
        
        return enrollmentMap;
    }
}
