/**
 * IncidentTriggerHandlerTest.cls
 */
@IsTest
private class IncidentTriggerHandlerTest {

    @IsTest
    static void testBeforeInsert_AutoAssignAndScore() {
        Test.startTest();
        Incident__c inc = new Incident__c(
            Name             = 'Trigger Test Incident',
            Severity__c      = 'High',
            Incident_Type__c = 'DDoS',
            Description__c   = 'Trigger auto logic',
            Source_IP__c     = '10.0.0.1',
            Incident_Date__c = Datetime.now()
        );
        insert inc;
        Test.stopTest();

        Incident__c result = [SELECT Status__c, Threat_Score__c FROM Incident__c WHERE Id = :inc.Id];
        System.assertEquals('New', result.Status__c, 'Status should be New');
        System.assertNotEquals(null, result.Threat_Score__c, 'Threat score should be set by trigger');
    }

    @IsTest
    static void testBeforeInsert_CriticalAutoElevate() {
        // Zero-Day + malicious IP → score >= 90 → severity auto-elevated to Critical
        Test.startTest();
        Incident__c inc = new Incident__c(
            Name             = 'Zero-Day Test',
            Severity__c      = 'High',
            Incident_Type__c = 'Zero-Day Exploit',
            Description__c   = 'Zero day test',
            Source_IP__c     = '192.168.100.99',
            Incident_Date__c = Datetime.now()
        );
        insert inc;
        Test.stopTest();

        Incident__c result = [SELECT Severity__c, Threat_Score__c FROM Incident__c WHERE Id = :inc.Id];
        System.assertEquals('Critical', result.Severity__c, 'Severity should be auto-elevated to Critical');
    }

    @IsTest
    static void testAfterInsert_ThreatLogCreated() {
        Test.startTest();
        Incident__c inc = new Incident__c(
            Name             = 'Threat Log Test',
            Severity__c      = 'Medium',
            Incident_Type__c = 'Phishing',
            Description__c   = 'Test threat log creation',
            Source_IP__c     = '8.8.8.8',
            Incident_Date__c = Datetime.now()
        );
        insert inc;
        Test.stopTest();

        List<Threat_Log__c> logs = [SELECT Id FROM Threat_Log__c WHERE Incident__c = :inc.Id];
        System.assertEquals(1, logs.size(), 'One initial threat log should be created per incident');
    }

    @IsTest
    static void testBeforeUpdate_ResolutionTime() {
        Incident__c inc = new Incident__c(
            Name             = 'Update Test',
            Severity__c      = 'Low',
            Incident_Type__c = 'Other',
            Description__c   = 'Test update',
            Source_IP__c     = '1.2.3.4',
            Incident_Date__c = Datetime.now().addHours(-5)
        );
        insert inc;

        Test.startTest();
        inc.Status__c = 'Resolved';
        update inc;
        Test.stopTest();

        Incident__c updated = [SELECT Resolution_Time__c FROM Incident__c WHERE Id = :inc.Id];
        System.assert(updated.Resolution_Time__c > 0, 'Resolution time should be set on resolve');
    }
}
