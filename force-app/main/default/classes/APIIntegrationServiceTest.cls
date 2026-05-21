/**
 * APIIntegrationServiceTest.cls
 * Uses HttpCalloutMock to test external API callouts.
 */
@IsTest
private class APIIntegrationServiceTest {

    // Mock HTTP response class
    private class MockHttpResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String  body;

        public MockHttpResponse(Integer code, String body) {
            this.statusCode = code;
            this.body       = body;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setBody(body);
            res.setStatus(statusCode == 200 ? 'OK' : 'Error');
            return res;
        }
    }

    @IsTest
    static void testCheckVirusTotal_Success() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, '{"data":{"attributes":{"last_analysis_stats":{"malicious":0}}}}'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.checkVirusTotal('8.8.8.8');
        Test.stopTest();
        System.assertEquals(true, result.get('success'));
        System.assertEquals('VirusTotal', result.get('source'));
    }

    @IsTest
    static void testCheckVirusTotal_Error() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(403, '{"error":"Forbidden"}'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.checkVirusTotal('1.2.3.4');
        Test.stopTest();
        System.assertEquals(false, result.get('success'));
    }

    @IsTest
    static void testFetchSplunkLogs() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, '{"results":[{"event":"test"}]}'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.fetchSplunkLogs('search index=security', 10);
        Test.stopTest();
        System.assertEquals(true, result.get('success'));
    }

    @IsTest
    static void testGetSplunkAlerts() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, '{"entry":[]}'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.getSplunkAlerts();
        Test.stopTest();
        System.assertEquals(true, result.get('success'));
    }

    @IsTest
    static void testQueryQRadarOffenses() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, '[{"id":1,"description":"test offense"}]'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.queryQRadarOffenses('status=OPEN');
        Test.stopTest();
        System.assertEquals(true, result.get('success'));
    }

    @IsTest
    static void testQueryQRadar_LogSources() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, '[{"id":1,"name":"Windows"}]'));
        Test.startTest();
        Map<String, Object> result = APIIntegrationService.queryQRadar(null);
        Test.stopTest();
        System.assertEquals(true, result.get('success'));
    }
}
