global virtual class IORHPriorityChangeNotification
implements Database.Batchable<SObject> {

    // ----------------------------------------
    // START - Pull histories from past 7 days
    // ----------------------------------------
    global Database.QueryLocator start(Database.BatchableContext bc) {
        Date startDate = Date.today().addDays(-7);
        Date endDate = Date.today();

        return Database.getQueryLocator([
            SELECT Id, ParentId, Field, OldValue, NewValue,
                   CreatedById, CreatedDate
            FROM Investment_Opportunity__History
            WHERE Field = 'Priority__c'
            AND CreatedDate >= :startDate
            AND CreatedDate <= :endDate
        ]);
    }

    global void execute(
        Database.BatchableContext bc,
        List<Investment_Opportunity__History> scope
    ) {
        if (scope.isEmpty()) return;

        Set<Id> oppIds = new Set<Id>();
        Set<Id> userIds = new Set<Id>();

        for (Investment_Opportunity__History h : scope) {
            oppIds.add(h.ParentId);
            userIds.add(h.CreatedById);
        }

        Map<Id, Investment_Opportunity__c> oppMap =
            new Map<Id, Investment_Opportunity__c>([
                SELECT Id, Name,
                       Business_Name__r.Name,
                       Deal_Lead__r.Name,
                       Staffing_Region__c
                FROM Investment_Opportunity__c
                WHERE Id IN :oppIds
            ]);

        Map<Id, User> userMap =
            new Map<Id, User>([
                SELECT Id, Name, Email
                FROM User
                WHERE Id IN :userIds
            ]);

        List<User> regionalHeads = [
            SELECT Id, Name, Email, Division
            FROM User
            WHERE IsActive = true
            AND Profile.Name = 'Regional Head'
            AND Division != null
        ];

        if (regionalHeads.isEmpty()) return;

        Date startDate = Date.today().addDays(-7);
        Date endDate = Date.today();

        String startDateStr = DateTime.newInstance(
            startDate,
            Time.newInstance(0, 0, 0, 0)
        ).format('d MMMM yyyy');
        String endDateStr = DateTime.newInstance(
            endDate,
            Time.newInstance(0, 0, 0, 0)
        ).format('d MMMM yyyy');

        for (User u : regionalHeads) {
            if (u.Email == null) continue;

            // Filter histories for the user's region
            List<Investment_Opportunity__History> regionalHistories =
                new List<Investment_Opportunity__History>();

            for (Investment_Opportunity__History h : scope) {
                Investment_Opportunity__c opp = oppMap.get(h.ParentId);
                if (opp != null && opp.Staffing_Region__c == u.Division) {
                    regionalHistories.add(h);
                }
            }

            if (regionalHistories.isEmpty()) continue;

            // Build HTML body
            String htmlBody =
                '<html><body style="font-family:Arial,sans-serif;' +
                'color:#333;font-size:12px;">' +
                '<h2 style="color:#2a8dc8;font-size:16px;">' +
                'Priority Changes - ' + u.Division + '</h2>' +
                '<p style="margin:2px 0;font-size:12px;">' +
                'Dear ' + u.Name + ',<br><br>' +
                'Below is a summary of priority changes for deals in the <b>' +
                u.Division + '</b> region from <strong>' +
                startDateStr + '</strong> to <strong>' +
                endDateStr + '</strong>.' +
                '</p>' +
                buildPriorityChangeTable(
                    regionalHistories,
                    oppMap,
                    userMap
                ) +
                '<br/><p style="font-size:11px;color:#777;">' +
                'This is an automated weekly summary of priority changes.' +
                '</p></body></html>';

            if (!Test.isRunningTest()) {
                Messaging.SingleEmailMessage email =
                    new Messaging.SingleEmailMessage();

                email.setToAddresses(new List<String>{ u.Email });
                email.setSubject(
                    'Priority changes from ' + startDateStr + ' to ' +
                    endDateStr + ' - ' + u.Division
                );
                email.setHtmlBody(htmlBody);
                email.setSaveAsActivity(false);

                Messaging.sendEmail(
                    new List<Messaging.SingleEmailMessage>{ email }
                );

                System.debug(
                    'Priority change email sent to ' +
                    u.Name + ' for region ' + u.Division
                );
            }
        }
    }

    private String buildPriorityChangeTable(
        List<Investment_Opportunity__History> histories,
        Map<Id, Investment_Opportunity__c> oppMap,
        Map<Id, User> userMap
    ) {
        String out =
            '<table style="width:100%;border-collapse:collapse;' +
            'font-size:12px;">' +
            '<tr style="background:#2a8dc8;color:white;font-weight:bold;">' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Project Name</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Business Name</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Previous Priority</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'New Priority</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Deal Lead</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Modified By</th>' +
            '<th style="padding:8px;border:1px solid #ccc;">' +
            'Modified Date</th>' +
            '</tr>';

        Boolean even = true;
        for (Investment_Opportunity__History h : histories) {
            Investment_Opportunity__c opp = oppMap.get(h.ParentId);
            User changedBy = userMap.get(h.CreatedById);

            String bgColor = even ? '#f9f9f9' : '#ffffff';
            // Highlight high priority
            if (h.NewValue == '1- Live') bgColor = '#ffe6e6';
            else if (h.NewValue == '2- High') bgColor = '#fff8cc';

            out += '<tr style="background:' + bgColor + ';">';
            even = !even;

            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                (opp != null ? opp.Name : '') + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                (opp != null && opp.Business_Name__r != null
                    ? opp.Business_Name__r.Name
                    : '') + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                h.OldValue + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                h.NewValue + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                (opp != null && opp.Deal_Lead__r != null
                    ? opp.Deal_Lead__r.Name
                    : '') + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                (changedBy != null ? changedBy.Name : '') + '</td>';
            out += '<td style="border:1px solid #ccc;padding:8px;">' +
                h.CreatedDate.format('d MMM yyyy') + '</td>';
            out += '</tr>';
        }

        out += '</table>';
        return out;
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('IORHPriorityChangeNotification batch finished.');
    }
}
