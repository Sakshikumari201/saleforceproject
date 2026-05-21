/**
 * DashboardControllerTest.cls
 */
@IsTest
private class DashboardControllerTest {

    @TestSetup
    static void setup() {
        List<Incident__c> incidents = new List<Incident__c>();
        String[] types    = new String[]{'Malware','Phishing','DDoS','Ransomware'};
        String[] statuses = new String[]{'New','In Progress','Escalated','Resolved'};
        String[] sevs     = new String[]{'Low','Medium','High','Critical'};
        for (Integer i = 0; i < 8; i++) {
            incidents.add(new Incident__c(
                Name             = 'Dashboard Inc ' + i,
                Severity__c      = sevs[Math.mod(i, 4)],
                Status__c        = statuses[Math.mod(i, 4)],
                Incident_Type__c = types[Math.mod(i, 4)],
                Description__c   = 'Test',
                Source_IP__c     = '8.8.8.8',
                Incident_Date__c = Datetime.now().addDays(-i),
                Threat_Score__c  = 50 + i
            ));
        }
        insert incidents;
    }

    @IsTest
    static void testGetDashboardSummary() {
        Test.startTest();
        Map<String, Object> result = DashboardController.getDashboardSummary();
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assert(result.containsKey('openIncidents'));
        System.assert(result.containsKey('criticalIncidents'));
    }

    @IsTest
    static void testGetIncidentsByStatus() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getIncidentsByStatus();
        Test.stopTest();
        System.assert(result.size() > 0);
    }

    @IsTest
    static void testGetIncidentsBySeverity() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getIncidentsBySeverity();
        Test.stopTest();
        System.assert(result.size() > 0);
    }

    @IsTest
    static void testGetMonthlyTrends() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getMonthlyTrends();
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testGetIncidentsByType() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getIncidentsByType();
        Test.stopTest();
        System.assert(result.size() > 0);
    }

    @IsTest
    static void testGetAnalystPerformance() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getAnalystPerformance();
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testGetCriticalIncidents() {
        Test.startTest();
        List<Incident__c> result = DashboardController.getCriticalIncidents();
        Test.stopTest();
        System.assertNotEquals(null, result);
    }
}
