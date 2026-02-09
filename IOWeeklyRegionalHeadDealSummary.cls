global class IOWeeklyRegionalHeadDealSummary
implements Database.Batchable<SObject> {

    // Month names for custom formatting
    public static final String[] MONTHS = new String[]{
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    };

    // -----------------------------------------------------------------
    // START: Get all active Regional Head users who have Division (region defined)
    // -----------------------------------------------------------------
    global Database.QueryLocator start(Database.BatchableContext bc) {
        Id testUserId = Test.isRunningTest()
            ? [SELECT Id FROM User WHERE Email = 'regionalhead1@test.com'
                AND Division = 'ANZ' LIMIT 1].Id
            : null;

        if (testUserId != null) {
            // Only return the test user in test context
            return Database.getQueryLocator([
                SELECT Id, Name, Email, Division
                FROM User
                WHERE Id = :testUserId
            ]);
        }

        // Normal runtime - return all Investment Team users
        return Database.getQueryLocator([
            SELECT Id, Name, Email, Division
            FROM User
            WHERE IsActive = true AND Profile.Name = 'Regional Head'
            AND Division != null
        ]);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        for (User u : (List<User>)scope) {
            String region = u.Division; // Region based on user's Division
            // Fetch deals for that region
            List<Investment_Opportunity__c> deals = [
                SELECT Id,
                       Name,
                       Phase__c,
                       Priority__c,
                       Staffing_Region__c,
                       Status_Last_Updated_On__c,
                       Business_Name__c,
                       Business_Name__r.Name,
                       Business_Name__r.Business_Overview__c,
                       Opportunity_Overview__c
                FROM Investment_Opportunity__c
                WHERE Staffing_Region__c = :region
                AND Final_Status__c = 'Active'
                AND (PRIORITY__c = '1- Live'
                     OR PRIORITY__c = '2- High'
                     OR PRIORITY__c = '3- Low')
                ORDER BY Priority__c ASC, Status_Last_Updated_On__c DESC
            ];

            if (deals.isEmpty()) {
                System.debug('No active deals found for region: ' +
                    region + ' / user: ' + u.Name);
                continue;
            }

            // -----------------------------
            // Build HTML Email
            // -----------------------------
            String today = formatDateCustom(Date.today());
            String html =
                '<html><body style="font-family:Arial, sans-serif;' +
                ' font-size:13px;color:#333;">';
            html += '<h2 style="color:#2a8dc8;font-size:16px;' +
                'margin-bottom:8px;">Weekly Active Deal Summary - ' +
                region + '</h2>';

            // Greeting with extra space between lines
            html += '<p style="margin:4px 0;">Dear ' + u.Name +
                ',<br><br>Here are the active deals for <b>' + region +
                '</b> as of <b>' + today + '</b>.</p>';

            // Table with space above and below
            html +=
                '<table style="width:100%;border-collapse:collapse;' +
                'font-size:12px;margin-top:10px;margin-bottom:10px;">' +
                '<tr style="background:#f2f2f2;">' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Project Name</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Business Name</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Business Overview</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Opportunity Overview</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Phase</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Priority</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'Status Last Updated On</th>' +
                '<th style="border:1px solid #ccc;padding:6px;">' +
                'View Deal</th>' +
                '</tr>';

            Boolean even = true;
            for (Investment_Opportunity__c d : deals) {
                String rowColor = even ? '#ffffff' : '#f9f9f9';
                even = !even;
                String link = System.URL.getOrgDomainUrl().toExternalForm()
                    + '/lightning/r/Investment_Opportunity__c/' + d.Id +
                    '/view';

                // Show Business Name if relationship exists, else blank
                String businessName = (d.Business_Name__r != null &&
                    d.Business_Name__r.Name != null)
                    ? d.Business_Name__r.Name
                    : '';
                String businessOverview = (d.Business_Name__r != null &&
                    d.Business_Name__r.Business_Overview__c != null)
                    ? d.Business_Name__r.Business_Overview__c
                    : '';

                String opportunityOverview = (d.Opportunity_Overview__c != null)
                    ? d.Opportunity_Overview__c
                    : '';

                // Format Status Last Updated On using custom method
                String statusDate = (d.Status_Last_Updated_On__c != null)
                    ? formatDateCustom(d.Status_Last_Updated_On__c)
                    : '';

                html += '<tr style="background:' + rowColor + ';">' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    d.Name + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    businessName + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    businessOverview + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    opportunityOverview + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    d.Phase__c + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    d.Priority__c + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    statusDate + '</td>' +
                    '<td style="border:1px solid #ccc;padding:6px;">' +
                    '<a href="' + link +
                    '" style="background:#2a8dc8;color:white;' +
                    'padding:4px 8px;font-size:11px;' +
                    'text-decoration:none;border-radius:3px;">View</a>' +
                    '</td>' +
                    '</tr>';
            }

            html += '</table>';
            // Optional extra gap after table
            html += '<div style="height:15px;"></div>';
            html += '</body></html>';

            // -----------------------------
            // Send Email
            // -----------------------------
            Messaging.SingleEmailMessage email =
                new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[]{ u.Email });
            email.setSubject('Weekly Active Deal Summary - ' + region);
            email.setHtmlBody(html);
            if (!Test.isRunningTest()) {
                Messaging.sendEmail(
                    new List<Messaging.SingleEmailMessage>{ email }
                );
                System.debug(
                    'Sent Weekly Regional Head Summary to ' +
                    u.Name + ' for region ' + region
                );
            }
        }
    }

    // -----------------------------------------------------------------
    // FINISH
    // -----------------------------------------------------------------
    global void finish(Database.BatchableContext bc) {
        System.debug('Weekly Regional Head Deal Summary batch completed.');
    }

    // -----------------------------------------------------------------
    // Helper: Format date as "dd MMM yyyy"
    // -----------------------------------------------------------------
    public static String formatDateCustom(Date d) {
        if (d == null) return '';
        return String.valueOf(d.day()) + ' ' + MONTHS[d.month() - 1] +
            ' ' + String.valueOf(d.year());
    }
}
