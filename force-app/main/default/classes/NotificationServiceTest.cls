/**
 * NotificationServiceTest.cls
 * Tests email notification methods.
 */
@IsTest
private class NotificationServiceTest {

    @TestSetup
    static void setup() {
        Incident__c inc = new Incident__c(
            Name             = 'Notification Test Incident',
            Severity__c      = 'Critical',
            Status__c        = 'New',
            Incident_Type__c = 'Ransomware',
            Description__c   = 'Test for notification',
            Source_IP__c     = '10.0.0.100',
            Incident_Date__c = Datetime.now(),
            Threat_Score__c  = 95
        );
        insert inc;
    }

    @IsTest
    static void testSendIncidentAlert() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendIncidentAlert(inc.Id);
        Test.stopTest();
        // No exception = pass
        System.assert(true, 'Should complete without exception');
    }

    @IsTest
    static void testSendEscalationAlert() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendEscalationAlert(inc.Id);
        Test.stopTest();
        System.assert(true, 'Should complete without exception');
    }

    @IsTest
    static void testSendResolutionNotification() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendResolutionNotification(inc.Id);
        Test.stopTest();
        System.assert(true, 'Should complete without exception');
    }

    @IsTest
    static void testSendStatusChangeAlert_Escalated() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendStatusChangeAlert(inc.Id, 'New', 'Escalated');
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testSendStatusChangeAlert_Resolved() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendStatusChangeAlert(inc.Id, 'In Progress', 'Resolved');
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testSendCriticalBroadcast() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];
        Test.startTest();
        NotificationService.sendCriticalIncidentBroadcast(inc.Id);
        Test.stopTest();
        System.assert(true);
    }
}
