/**
 * ThreatAnalysisServiceTest.cls
 * Tests for AI threat scoring, severity prediction, and categorization.
 */
@IsTest
private class ThreatAnalysisServiceTest {

    @IsTest
    static void testCalculateThreatScore_Ransomware_Critical() {
        Test.startTest();
        Decimal score = ThreatAnalysisService.calculateThreatScore('Ransomware', 'Critical', '10.0.0.5');
        Test.stopTest();
        System.assert(score > 0, 'Score should be positive');
        System.assert(score <= 100, 'Score should not exceed 100');
    }

    @IsTest
    static void testCalculateThreatScore_MaliciousIp() {
        Test.startTest();
        Decimal scoreWithMalicious = ThreatAnalysisService.calculateThreatScore('Malware', 'High', '192.168.100.1');
        Decimal scoreNormal        = ThreatAnalysisService.calculateThreatScore('Malware', 'High', '8.8.8.8');
        Test.stopTest();
        System.assert(scoreWithMalicious >= scoreNormal, 'Malicious IP should produce higher or equal score');
    }

    @IsTest
    static void testPredictSeverity_CriticalExpected() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Zero-Day Exploit', '192.168.100.5');
        Test.stopTest();
        System.assertEquals('Critical', severity, 'Zero-day from malicious IP should be Critical');
    }

    @IsTest
    static void testPredictSeverity_LowExpected() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Other', '8.8.8.8');
        Test.stopTest();
        System.assertNotEquals(null, severity, 'Should return a severity');
    }

    @IsTest
    static void testCategorizeThreat_APT() {
        Test.startTest();
        String category = ThreatAnalysisService.categorizeThreat('Ransomware', 90);
        Test.stopTest();
        System.assertEquals('APT (Advanced Persistent Threat)', category);
    }

    @IsTest
    static void testCategorizeThreat_LowRisk() {
        Test.startTest();
        String category = ThreatAnalysisService.categorizeThreat('Other', 20);
        Test.stopTest();
        System.assertEquals('Low-Risk Anomaly', category);
    }

    @IsTest
    static void testAnalyzeThreat_ReturnsMap() {
        Test.startTest();
        Map<String, Object> result = ThreatAnalysisService.analyzeThreat('Phishing', '10.0.0.1');
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result map should not be null');
        System.assert(result.containsKey('threatScore'), 'Should contain threatScore');
        System.assert(result.containsKey('predictedSeverity'), 'Should contain predictedSeverity');
        System.assert(result.containsKey('category'), 'Should contain category');
        System.assert(result.containsKey('recommendation'), 'Should contain recommendation');
    }

    @IsTest
    static void testAnalyzeThreat_NullIp() {
        Test.startTest();
        Map<String, Object> result = ThreatAnalysisService.analyzeThreat('DDoS', null);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }
}
