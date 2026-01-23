@IsTest
private class EmailAlertServiceTest {
    @IsTest
    static void sendAlert_requiresRecipients() {
        EmailAlertService.SendRequest request = new EmailAlertService.SendRequest();
        request.subject = 'Alert';
        request.plainBody = 'Body';

        EmailAlertService.SendResult result = EmailAlertService.sendAlert(request);

        System.assertEquals(false, result.success);
        System.assert(result.errorMessage.contains('recipient'));
    }

    @IsTest
    static void sendAlert_requiresSubject() {
        EmailAlertService.SendRequest request = new EmailAlertService.SendRequest();
        request.toAddresses = new List<String> { 'ops@example.com' };
        request.plainBody = 'Body';

        EmailAlertService.SendResult result = EmailAlertService.sendAlert(request);

        System.assertEquals(false, result.success);
        System.assert(result.errorMessage.contains('Subject'));
    }

    @IsTest
    static void sendAlert_requiresBody() {
        EmailAlertService.SendRequest request = new EmailAlertService.SendRequest();
        request.toAddresses = new List<String> { 'ops@example.com' };
        request.subject = 'Alert';

        EmailAlertService.SendResult result = EmailAlertService.sendAlert(request);

        System.assertEquals(false, result.success);
        System.assert(result.errorMessage.contains('plain body'));
    }

    @IsTest
    static void sendAlertFromFlow_mapsFields() {
        EmailAlertService.FlowAlertRequest flowRequest = new EmailAlertService.FlowAlertRequest();
        flowRequest.subject = 'Alert';
        flowRequest.body = 'Plain body';
        flowRequest.toAddresses = 'one@example.com, two@example.com';
        flowRequest.ccAddresses = 'cc@example.com';
        flowRequest.bccAddresses = 'bcc@example.com';
        flowRequest.replyTo = 'reply@example.com';
        flowRequest.useSignature = false;
        flowRequest.saveAsActivity = false;

        Test.startTest();
        List<EmailAlertService.FlowAlertResult> results = EmailAlertService.sendAlertFromFlow(
            new List<EmailAlertService.FlowAlertRequest> { flowRequest }
        );
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(false, results[0].success);
        System.assertNotEquals(null, results[0].errorMessage);
    }
}
