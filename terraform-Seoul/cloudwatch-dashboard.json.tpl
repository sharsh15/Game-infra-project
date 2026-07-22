{
  "widgets": [
    {
      "type": "text",
      "x": 0, "y": 0, "width": 24, "height": 1,
      "properties": {
        "markdown": "# Game Backend — EKS Monitoring (${region})\n**${cluster_name}** · Namespace: GameBackend · Logs: ${log_group} · [Open Logs Insights](https://${region}.console.aws.amazon.com/cloudwatch/home?region=${region}#logsV2:logs-insights)"
      }
    },

    {
      "type": "text",
      "x": 0, "y": 1, "width": 24, "height": 1,
      "properties": {
        "markdown": "**Drill-down:** click any log row for full JSON. **User census** table below lists **all registered users** from MongoDB (refreshed every 30s). Set dashboard time range to **Last 1 hour**."
      }
    },

    {
      "type": "text",
      "x": 0, "y": 2, "width": 24, "height": 1,
      "properties": { "markdown": "## Users & Purchases — KPI + Drill-down" }
    },
    {
      "type": "metric",
      "x": 0, "y": 3, "width": 6, "height": 3,
      "properties": {
        "title": "Total Users",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_total_users"]]
      }
    },
    {
      "type": "metric",
      "x": 6, "y": 3, "width": 6, "height": 3,
      "properties": {
        "title": "Active Users (24h)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_active_users"]]
      }
    },
    {
      "type": "metric",
      "x": 12, "y": 3, "width": 6, "height": 3,
      "properties": {
        "title": "Purchases Completed (24h)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "PURCHASE_COMPLETED"]]
      }
    },
    {
      "type": "metric",
      "x": 18, "y": 3, "width": 6, "height": 3,
      "properties": {
        "title": "Purchase Failed (24h)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "PURCHASE_FAILED"]]
      }
    },
    {
      "type": "log",
      "x": 0, "y": 6, "width": 6, "height": 8,
      "properties": {
        "title": "All registered users (MongoDB census)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.container_name = \"game-backend\"\n| filter log_processed.action = \"user_census\"\n| fields @timestamp, log_processed.userId as userId, log_processed.userName as userName, log_processed.level as level, log_processed.gems as gems, log_processed.login_time as last_login, log_processed.active_24h as active_24h, log_processed.events_24h as events_24h, log_processed.logins_24h as logins, log_processed.purchases_ok_24h as purchases_ok, log_processed.purchases_fail_24h as purchases_fail, log_processed.purchase_missing_24h as delivery_missing, log_processed.quests_24h as quests, log_processed.creatures_24h as creatures\n| sort @timestamp desc\n| dedup userId\n| limit 100",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 6, "y": 6, "width": 6, "height": 8,
      "properties": {
        "title": "Who logged in (dashboard time range)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.container_name = \"game-backend\"\n| filter log_processed.action = \"user_login\" or log_processed.eventType = \"USER_LOGIN\"\n| fields @timestamp, log_processed.userId as userId, log_processed.userName as userName\n| sort @timestamp desc\n| limit 50",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 12, "y": 6, "width": 6, "height": 8,
      "properties": {
        "title": "Who purchased (dashboard time range)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.container_name = \"game-backend\"\n| filter log_processed.action = \"purchase_completed\" or log_processed.eventType = \"PURCHASE_COMPLETED\"\n| fields @timestamp, log_processed.userId as userId, log_processed.userName as userName, log_processed.productId as product, log_processed.transactionId as txn, log_processed.platform as platform, log_processed.price as price\n| sort @timestamp desc\n| limit 50",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 18, "y": 6, "width": 6, "height": 8,
      "properties": {
        "title": "Who failed purchase (dashboard time range)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.container_name = \"game-backend\"\n| filter log_processed.action = \"purchase_failed\" or log_processed.eventType = \"PURCHASE_FAILED\"\n| fields @timestamp, log_processed.userId as userId, log_processed.userName as userName, log_processed.productId as product, log_processed.transactionId as txn, log_processed.error as error, log_processed.reason as reason\n| sort @timestamp desc\n| limit 50",
        "view": "table"
      }
    },

    {
      "type": "text",
      "x": 0, "y": 14, "width": 24, "height": 1,
      "properties": { "markdown": "## User-level activity (per user, per action)" }
    },
    {
      "type": "log",
      "x": 0, "y": 15, "width": 12, "height": 9,
      "properties": {
        "title": "Activity count by user + action",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.container_name = \"game-backend\"\n| filter ispresent(log_processed.userId)\n| filter log_processed.action != \"user_census\"\n| stats count() as events by log_processed.userId as userId, log_processed.userName as userName, log_processed.action as action\n| sort events desc\n| limit 100",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 12, "y": 15, "width": 12, "height": 9,
      "properties": {
        "title": "User event timeline (click row for details)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.container_name = \"game-backend\"\n| filter ispresent(log_processed.userId)\n| filter log_processed.action != \"user_census\"\n| fields @timestamp, log_processed.userId as userId, log_processed.userName as userName, log_processed.action as action, log_processed.eventType as event, log_processed.productId as product, log_processed.transactionId as txn, log_processed.platform as platform, log_processed.error as error\n| sort @timestamp desc\n| limit 200",
        "view": "table"
      }
    },

    {
      "type": "text",
      "x": 0, "y": 24, "width": 24, "height": 1,
      "properties": { "markdown": "## System Health" }
    },
    {
      "type": "metric",
      "x": 0, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "MongoDB (1=connected)",
        "region": "${region}", "period": 60, "stat": "Minimum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_database_connections", "database", "mongodb"]],
        "yAxis": { "left": { "min": 0, "max": 1 } }
      }
    },
    {
      "type": "metric",
      "x": 4, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "Redis (1=connected)",
        "region": "${region}", "period": 60, "stat": "Minimum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_database_connections", "database", "redis"]],
        "yAxis": { "left": { "min": 0, "max": 1 } }
      }
    },
    {
      "type": "metric",
      "x": 8, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "Users w/ Logs (24h)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_mongodb_users_with_logs_24h"]]
      }
    },
    {
      "type": "metric",
      "x": 12, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "Game Sessions",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_game_sessions_active"]]
      }
    },
    {
      "type": "metric",
      "x": 16, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "Delivery Missing (24h)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "singleValue", "sparkline": true,
        "metrics": [["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "PURCHASE_DELIVERY_MISSING"]]
      }
    },
    {
      "type": "metric",
      "x": 20, "y": 25, "width": 4, "height": 3,
      "properties": {
        "title": "Success Rate %",
        "region": "${region}", "period": 60,
        "view": "singleValue",
        "metrics": [
          ["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "PURCHASE_COMPLETED", { "id": "ok", "stat": "Maximum" }],
          ["...", "event_type", "PURCHASE_FAILED", { "id": "fail", "stat": "Maximum" }],
          ["...", "event_type", "PURCHASE_DELIVERY_MISSING", { "id": "miss", "stat": "Maximum" }],
          [{ "expression": "100*ok/IF(ok+fail+miss>0,ok+fail+miss,1)", "label": "Success %", "id": "rate" }]
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 28, "width": 24, "height": 1,
      "properties": { "markdown": "## Economy & Events" }
    },
    {
      "type": "metric",
      "x": 0, "y": 29, "width": 12, "height": 5,
      "properties": {
        "title": "Economy Events (24h snapshot)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "bar",
        "metrics": [
          ["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "CREATURE_PURCHASED"],
          ["...", "event_type", "CARD_PACK_OPENED"],
          ["...", "event_type", "COINS_SPENT"],
          ["...", "event_type", "BUILDING_CREATED"],
          ["...", "event_type", "CURRENCY_CONVERTED"]
        ]
      }
    },
    {
      "type": "metric",
      "x": 12, "y": 29, "width": 12, "height": 5,
      "properties": {
        "title": "Purchase Issues Over Time",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "timeSeries",
        "metrics": [
          ["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "PURCHASE_FAILED"],
          ["...", "event_type", "PURCHASE_DELIVERY_MISSING"],
          ["...", "event_type", "PURCHASE_COMPLETED"]
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 34, "width": 24, "height": 1,
      "properties": { "markdown": "## HTTP Traffic" }
    },
    {
      "type": "metric",
      "x": 0, "y": 35, "width": 14, "height": 6,
      "properties": {
        "title": "HTTP Requests / min (all status codes)",
        "region": "${region}", "period": 60,
        "view": "timeSeries", "stacked": true,
        "metrics": [
          [{ "expression": "RATE(SEARCH('{GameBackend,status_code} MetricName=\"game_backend_http_requests_total\"', 'Maximum', 60))*60", "id": "e1", "region": "${region}" }]
        ]
      }
    },
    {
      "type": "metric",
      "x": 14, "y": 35, "width": 5, "height": 6,
      "properties": {
        "title": "4xx / min",
        "region": "${region}", "period": 60,
        "view": "timeSeries",
        "metrics": [
          ["GameBackend", "game_backend_http_requests_total", "status_code", "400", { "id": "m400", "stat": "Maximum", "visible": false }],
          ["...", "status_code", "401", { "id": "m401", "stat": "Maximum", "visible": false }],
          ["...", "status_code", "404", { "id": "m404", "stat": "Maximum", "visible": false }],
          [{ "expression": "(RATE(m400)+RATE(m401)+RATE(m404))*60", "label": "4xx/min", "id": "e4xx" }]
        ]
      }
    },
    {
      "type": "metric",
      "x": 19, "y": 35, "width": 5, "height": 6,
      "properties": {
        "title": "5xx / min",
        "region": "${region}", "period": 60,
        "view": "timeSeries",
        "metrics": [
          ["GameBackend", "game_backend_http_requests_total", "status_code", "500", { "id": "m500", "stat": "Maximum", "visible": false }],
          ["...", "status_code", "502", { "id": "m502", "stat": "Maximum", "visible": false }],
          ["...", "status_code", "503", { "id": "m503", "stat": "Maximum", "visible": false }],
          [{ "expression": "(RATE(m500)+RATE(m502)+RATE(m503))*60", "label": "5xx/min", "id": "e5xx" }]
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 41, "width": 24, "height": 1,
      "properties": { "markdown": "## MongoDB Audit Events" }
    },
    {
      "type": "metric",
      "x": 0, "y": 42, "width": 16, "height": 6,
      "properties": {
        "title": "All Event Types (24h count)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "timeSeries",
        "metrics": [
          [{ "expression": "SEARCH('{GameBackend,event_type} MetricName=\"game_backend_mongodb_logs_24h\"', 'Maximum', 60)", "id": "e1", "region": "${region}" }]
        ]
      }
    },
    {
      "type": "metric",
      "x": 16, "y": 42, "width": 8, "height": 6,
      "properties": {
        "title": "Top Events (current)",
        "region": "${region}", "period": 60, "stat": "Maximum",
        "view": "bar",
        "metrics": [
          ["GameBackend", "game_backend_mongodb_logs_24h", "event_type", "USER_LOGIN"],
          ["...", "event_type", "CREATURE_PURCHASED"],
          ["...", "event_type", "QUEST_REWARD_CLAIMED"],
          ["...", "event_type", "PURCHASE_DELIVERY_MISSING"],
          ["...", "event_type", "API_REQUEST"]
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 48, "width": 24, "height": 1,
      "properties": { "markdown": "## Infrastructure (Container Insights)" }
    },
    {
      "type": "metric",
      "x": 0, "y": 49, "width": 8, "height": 5,
      "properties": {
        "title": "Pod CPU %",
        "region": "${region}", "period": 60, "stat": "Average",
        "view": "timeSeries",
        "metrics": [
          ["ContainerInsights", "pod_cpu_utilization", "ClusterName", "${cluster_name}", "Namespace", "game-app"]
        ],
        "annotations": {
          "horizontal": [{ "label": "Alarm threshold", "value": 80, "color": "#ff7f0e" }]
        }
      }
    },
    {
      "type": "metric",
      "x": 8, "y": 49, "width": 8, "height": 5,
      "properties": {
        "title": "Pod Memory %",
        "region": "${region}", "period": 60, "stat": "Average",
        "view": "timeSeries",
        "metrics": [
          ["ContainerInsights", "pod_memory_utilization", "ClusterName", "${cluster_name}", "Namespace", "game-app"]
        ]
      }
    },
    {
      "type": "metric",
      "x": 16, "y": 49, "width": 8, "height": 5,
      "properties": {
        "title": "Pod Restarts",
        "region": "${region}", "period": 300, "stat": "Sum",
        "view": "timeSeries",
        "metrics": [
          ["ContainerInsights", "pod_number_of_container_restarts", "ClusterName", "${cluster_name}", "Namespace", "game-app"]
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 54, "width": 24, "height": 1,
      "properties": { "markdown": "## Alarms" }
    },
    {
      "type": "alarm",
      "x": 0, "y": 55, "width": 24, "height": 3,
      "properties": {
        "title": "Active Alarms",
        "alarms": [
          "${alarm_high_cpu_arn}",
          "${alarm_mongodb_arn}",
          "${alarm_restarts_arn}"
        ]
      }
    },

    {
      "type": "text",
      "x": 0, "y": 58, "width": 24, "height": 1,
      "properties": { "markdown": "## Live Logs — game-backend stdout" }
    },
    {
      "type": "log",
      "x": 0, "y": 59, "width": 24, "height": 8,
      "properties": {
        "title": "Recent Logs (all)",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.labels.app = \"game-backend\"\n| fields @timestamp, kubernetes.pod_name as pod, log as message\n| sort @timestamp desc\n| limit 100",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 0, "y": 67, "width": 12, "height": 6,
      "properties": {
        "title": "Errors & Warnings",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.labels.app = \"game-backend\"\n| filter log like /error|Error|ERROR|warn|WARN|fail|FAIL|exception|Exception/\n| fields @timestamp, kubernetes.pod_name as pod, log as message\n| sort @timestamp desc\n| limit 50",
        "view": "table"
      }
    },
    {
      "type": "log",
      "x": 12, "y": 67, "width": 12, "height": 6,
      "properties": {
        "title": "Purchase & Login Events",
        "region": "${region}",
        "query": "SOURCE '${log_group}'\n| filter kubernetes.namespace_name = \"game-app\"\n| filter kubernetes.labels.app = \"game-backend\"\n| filter log like /PURCHASE|purchase|USER_LOGIN|login|IAP|iap/\n| fields @timestamp, kubernetes.pod_name as pod, log as message\n| sort @timestamp desc\n| limit 50",
        "view": "table"
      }
    }
  ]
}
