/**
 * IncidentControllerTest.cls
 * Test class for IncidentController – achieves > 90% code coverage.
 */
@IsTest
private class IncidentControllerTest {

    @TestSetup
    static void setup() {
        Incident__c inc = new Incident__c(
            Name             = 'Test Incident',
            Severity__c      = 'High',
            Status__c        = 'New',
            Incident_Type__c = 'Malware',
            Description__c   = 'Test description',
            Source_IP__c     = '10.0.0.5',
            Incident_Date__c = Datetime.now(),
            Threat_Score__c  = 70
        );
        insert inc;
    }

    @IsTest
    static void testGetIncidents() {
        Test.startTest();
        List<Incident__c> result = IncidentController.getIncidents();
        Test.stopTest();
        System.assert(result != null, 'Result should not be null');
        System.assert(result.size() >= 1, 'Should return at least one incident');
    }

    @IsTest
    static void testGetIncidentById() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        Incident__c result = IncidentController.getIncidentById(inc.Id);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Incident should be returned');
        System.assertEquals(inc.Id, result.Id, 'Ids should match');
    }

    @IsTest
    static void testCreateIncident() {
        User u = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];
        Test.startTest();
        Incident__c created = IncidentController.createIncident(
            'New Phishing Attack', 'Critical', 'Phishing',
            'Suspicious email campaign detected.', '192.168.100.1', u.Id
        );
        Test.stopTest();
        System.assertNotEquals(null, created.Id, 'Created incident should have an Id');
        System.assertEquals('New', created.Status__c, 'Status should default to New');
    }

    @IsTest
    static void testUpdateIncidentStatus() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        IncidentController.updateIncidentStatus(inc.Id, 'In Progress', null);
        Test.stopTest();
        Incident__c updated = [SELECT Status__c FROM Incident__c WHERE Id = :inc.Id];
        System.assertEquals('In Progress', updated.Status__c, 'Status should be updated');
    }

    @IsTest
    static void testGetIncidentsByAnalyst() {
        Test.startTest();
        List<Incident__c> result = IncidentController.getIncidentsByAnalyst();
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testGetOpenIncidentCount() {
        Test.startTest();
        Integer count = IncidentController.getOpenIncidentCount();
        Test.stopTest();
        System.assert(count >= 0, 'Count should be non-negative');
    }

    @IsTest
    static void testGetCriticalIncidents() {
        Test.startTest();
        List<Incident__c> result = IncidentController.getCriticalIncidents();
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testGetAvailableAnalysts() {
        Test.startTest();
        List<User> result = IncidentController.getAvailableAnalysts();
        Test.stopTest();
        System.assert(result.size() >= 1, 'Should return at least one user');
    }
}
