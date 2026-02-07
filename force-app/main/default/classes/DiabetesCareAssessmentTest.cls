/**
 * Test class for DiabetesCareAssessment
 * 
 * Tests the patient diabetes care assessment functionality including:
 * - HbA1c risk categorization
 * - Program enrollment checking
 * - Error handling
 * 
 * @author Metro Health IT Team
 * @date 2025
 */
@isTest
private class DiabetesCareAssessmentTest {
    
    /**
     * Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        // Create a test Account (Patient)
        Account testPatient = new Account(
            FirstName = 'Test',
            LastName = 'Patient',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert testPatient;
        
        // Create HbA1c CodeSet
        CodeSet hba1cCode = new CodeSet(
            Name = 'HbA1c',
            Code = 'HbA1c'
        );
        insert hba1cCode;
        
        // Create a Unit of Measure for percentage
        UnitOfMeasure percentUnit = new UnitOfMeasure(
            Name = 'TestPercentage',
            UnitCode = 'PCT'
        );
        insert percentUnit;
        
        // Create a Care Observation for the patient
        CareObservation observation = new CareObservation(
            Name = 'Test HbA1c Observation',
            ObservedSubjectId = testPatient.Id,
            CodeId = hba1cCode.Id,
            ObservedValueNumerator = 8.5,
            ObservedValueType = 'Quantity',
            ObservationStatus = 'Final',
            EffectiveDateTime = DateTime.now(),
            ObservedValueUnitId = percentUnit.Id
        );
        insert observation;
        
        // Create a Diabetes Care Program
        CareProgram diabetesProgram = new CareProgram(
            Name = 'Diabetes Management Program',
            Status = 'Active',
            StartDate = Date.today().addDays(-30)
        );
        insert diabetesProgram;
        
        // Enroll patient in the program
        CareProgramEnrollee enrollee = new CareProgramEnrollee(
            AccountId = testPatient.Id,
            CareProgramId = diabetesProgram.Id,
            Status = 'Active',
            Name = 'Test Enrollee'
        );
        insert enrollee;
    }
    
    /**
     * Test successful assessment with HbA1c in "Needs Attention" range
     */
    @isTest
    static void testAssessPatient_NeedsAttention() {
        // Get test patient
        Account patient = [SELECT Id FROM Account WHERE LastName = 'Patient' LIMIT 1];
        
        // Create request
        DiabetesCareAssessment.AssessmentRequest request = new DiabetesCareAssessment.AssessmentRequest();
        request.patientId = patient.Id;
        request.daysLookback = 30;
        
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>{ request };
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, results.size(), 'Should return one result');
        DiabetesCareAssessment.AssessmentResult result = results[0];
        System.assertEquals(patient.Id, result.patientId, 'Patient ID should match');
        System.assertEquals(8.5, result.hba1cValue, 'HbA1c value should be 8.5');
        System.assertEquals('Needs Attention', result.riskCategory, 'Risk category should be Needs Attention');
        System.assertEquals(true, result.isInDiabetesProgram, 'Patient should be in diabetes program');
        System.assertEquals(null, result.errorMessage, 'No error message expected');
    }
    
    /**
     * Test assessment with HbA1c in "Well Controlled" range
     */
    @isTest
    static void testAssessPatient_WellControlled() {
        // Get test patient and update observation
        Account patient = [SELECT Id FROM Account WHERE LastName = 'Patient' LIMIT 1];
        CareObservation obs = [SELECT Id FROM CareObservation WHERE ObservedSubjectId = :patient.Id LIMIT 1];
        obs.ObservedValueNumerator = 6.5;
        update obs;
        
        DiabetesCareAssessment.AssessmentRequest request = new DiabetesCareAssessment.AssessmentRequest(patient.Id, 30);
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>{ request };
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals('Well Controlled', results[0].riskCategory, 'Risk category should be Well Controlled');
    }
    
    /**
     * Test assessment with HbA1c in "High Risk/Urgent" range
     */
    @isTest
    static void testAssessPatient_HighRisk() {
        // Get test patient and update observation
        Account patient = [SELECT Id FROM Account WHERE LastName = 'Patient' LIMIT 1];
        CareObservation obs = [SELECT Id FROM CareObservation WHERE ObservedSubjectId = :patient.Id LIMIT 1];
        obs.ObservedValueNumerator = 9.5;
        update obs;
        
        DiabetesCareAssessment.AssessmentRequest request = new DiabetesCareAssessment.AssessmentRequest(patient.Id, 30);
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>{ request };
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals('High Risk/Urgent', results[0].riskCategory, 'Risk category should be High Risk/Urgent');
    }
    
    /**
     * Test assessment with no HbA1c data available
     */
    @isTest
    static void testAssessPatient_NoDataAvailable() {
        // Create a new patient without observations
        Account newPatient = new Account(
            FirstName = 'New',
            LastName = 'TestPatient',
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
        );
        insert newPatient;
        
        DiabetesCareAssessment.AssessmentRequest request = new DiabetesCareAssessment.AssessmentRequest();
        request.patientId = newPatient.Id;
        
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>{ request };
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals('No Data Available', results[0].riskCategory, 'Risk category should be No Data Available');
        System.assertEquals(false, results[0].isInDiabetesProgram, 'New patient should not be in diabetes program');
    }
    
    /**
     * Test with empty request list
     */
    @isTest
    static void testAssessPatient_EmptyRequest() {
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>();
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return empty list for empty request');
    }
    
    /**
     * Test with null request list
     */
    @isTest
    static void testAssessPatient_NullRequest() {
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(null);
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return empty list for null request');
    }
    
    /**
     * Test with null patient ID in request
     */
    @isTest
    static void testAssessPatient_NullPatientId() {
        DiabetesCareAssessment.AssessmentRequest request = new DiabetesCareAssessment.AssessmentRequest();
        request.patientId = null;
        
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>{ request };
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals(0, results.size(), 'Should return empty list for null patient ID');
    }
    
    /**
     * Test bulk processing with multiple patients
     */
    @isTest
    static void testAssessPatient_BulkProcessing() {
        // Get existing test patient
        Account existingPatient = [SELECT Id FROM Account WHERE LastName = 'Patient' LIMIT 1];
        
        // Create additional patients
        List<Account> newPatients = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            newPatients.add(new Account(
                FirstName = 'Bulk',
                LastName = 'Patient' + i,
                RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId()
            ));
        }
        insert newPatients;
        
        // Create requests for all patients
        List<DiabetesCareAssessment.AssessmentRequest> requests = new List<DiabetesCareAssessment.AssessmentRequest>();
        requests.add(new DiabetesCareAssessment.AssessmentRequest(existingPatient.Id, 30));
        for (Account p : newPatients) {
            requests.add(new DiabetesCareAssessment.AssessmentRequest(p.Id, 30));
        }
        
        Test.startTest();
        List<DiabetesCareAssessment.AssessmentResult> results = DiabetesCareAssessment.assessPatient(requests);
        Test.stopTest();
        
        System.assertEquals(6, results.size(), 'Should return results for all 6 patients');
    }
    
    /**
     * Test AssessmentResult default constructor
     */
    @isTest
    static void testAssessmentResultConstructors() {
        // Test default constructor
        DiabetesCareAssessment.AssessmentResult result1 = new DiabetesCareAssessment.AssessmentResult();
        System.assertEquals(null, result1.patientId, 'Default constructor should have null patientId');
        
        // Test parameterized constructor
        Id fakeId = '001000000000001';
        DiabetesCareAssessment.AssessmentResult result2 = new DiabetesCareAssessment.AssessmentResult(fakeId);
        System.assertEquals(fakeId, result2.patientId, 'Parameterized constructor should set patientId');
    }
}
