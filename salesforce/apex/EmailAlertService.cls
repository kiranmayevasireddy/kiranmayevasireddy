public with sharing class EmailAlertService {
    public class SendRequest {
        public List<String> toAddresses;
        public String subject;
        public String plainBody;
        public String htmlBody;
        public String orgWideEmailAddressId;
        public Boolean useSignature;
        public Boolean saveAsActivity;
        public List<String> ccAddresses;
        public List<String> bccAddresses;
        public String replyTo;
    }

    public class SendResult {
        public Boolean success;
        public String errorMessage;
    }

    public static SendResult sendAlert(SendRequest request) {
        SendResult result = new SendResult();
        if (request == null) {
            return fail(result, 'Request cannot be null.');
        }
        if (request.toAddresses == null || request.toAddresses.isEmpty()) {
            return fail(result, 'At least one recipient is required.');
        }
        if (String.isBlank(request.subject)) {
            return fail(result, 'Subject is required.');
        }
        if (String.isBlank(request.plainBody) && String.isBlank(request.htmlBody)) {
            return fail(result, 'Provide a plain body or an HTML body.');
        }

        Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
        message.setToAddresses(request.toAddresses);
        if (request.ccAddresses != null && !request.ccAddresses.isEmpty()) {
            message.setCcAddresses(request.ccAddresses);
        }
        if (request.bccAddresses != null && !request.bccAddresses.isEmpty()) {
            message.setBccAddresses(request.bccAddresses);
        }
        message.setSubject(request.subject);
        if (!String.isBlank(request.plainBody)) {
            message.setPlainTextBody(request.plainBody);
        }
        if (!String.isBlank(request.htmlBody)) {
            message.setHtmlBody(request.htmlBody);
        }
        if (!String.isBlank(request.orgWideEmailAddressId)) {
            message.setOrgWideEmailAddressId(request.orgWideEmailAddressId);
        }
        if (request.useSignature != null) {
            message.setUseSignature(request.useSignature);
        }
        if (request.saveAsActivity != null) {
            message.setSaveAsActivity(request.saveAsActivity);
        }
        if (!String.isBlank(request.replyTo)) {
            message.setReplyTo(request.replyTo);
        }

        Messaging.SendEmailResult[] sendResults = Messaging.sendEmail(
            new Messaging.SingleEmailMessage[] { message },
            false
        );

        if (sendResults == null || sendResults.isEmpty() || !sendResults[0].isSuccess()) {
            String messageText = 'Unknown error sending email.';
            if (sendResults != null && !sendResults.isEmpty() && sendResults[0].getErrors() != null
                && !sendResults[0].getErrors().isEmpty()) {
                messageText = sendResults[0].getErrors()[0].getMessage();
            }
            return fail(result, messageText);
        }

        result.success = true;
        return result;
    }

    private static SendResult fail(SendResult result, String message) {
        result.success = false;
        result.errorMessage = message;
        return result;
    }

    public class FlowAlertRequest {
        @InvocableVariable(required=true)
        public String subject;

        @InvocableVariable(required=true)
        public String body;

        @InvocableVariable
        public String htmlBody;

        @InvocableVariable(required=true)
        public String toAddresses;

        @InvocableVariable
        public String ccAddresses;

        @InvocableVariable
        public String bccAddresses;

        @InvocableVariable
        public String orgWideEmailAddressId;

        @InvocableVariable
        public Boolean useSignature;

        @InvocableVariable
        public Boolean saveAsActivity;

        @InvocableVariable
        public String replyTo;
    }

    public class FlowAlertResult {
        @InvocableVariable
        public Boolean success;

        @InvocableVariable
        public String errorMessage;
    }

    @InvocableMethod(label='Send Email Alert' description='Send a simple email alert.')
    public static List<FlowAlertResult> sendAlertFromFlow(List<FlowAlertRequest> requests) {
        List<FlowAlertResult> results = new List<FlowAlertResult>();
        if (requests == null || requests.isEmpty()) {
            return results;
        }

        for (FlowAlertRequest flowRequest : requests) {
            SendRequest request = new SendRequest();
            request.subject = flowRequest.subject;
            request.plainBody = flowRequest.body;
            request.htmlBody = flowRequest.htmlBody;
            request.toAddresses = splitAddresses(flowRequest.toAddresses);
            request.ccAddresses = splitAddresses(flowRequest.ccAddresses);
            request.bccAddresses = splitAddresses(flowRequest.bccAddresses);
            request.orgWideEmailAddressId = flowRequest.orgWideEmailAddressId;
            request.useSignature = flowRequest.useSignature;
            request.saveAsActivity = flowRequest.saveAsActivity;
            request.replyTo = flowRequest.replyTo;

            SendResult sendResult = sendAlert(request);
            FlowAlertResult flowResult = new FlowAlertResult();
            flowResult.success = sendResult.success;
            flowResult.errorMessage = sendResult.errorMessage;
            results.add(flowResult);
        }

        return results;
    }

    private static List<String> splitAddresses(String rawAddresses) {
        if (String.isBlank(rawAddresses)) {
            return new List<String>();
        }
        List<String> addresses = new List<String>();
        for (String part : rawAddresses.split('[,;\\s]+')) {
            String trimmed = part != null ? part.trim() : null;
            if (!String.isBlank(trimmed)) {
                addresses.add(trimmed);
            }
        }
        return addresses;
    }
}
