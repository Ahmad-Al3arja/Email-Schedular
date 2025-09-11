using EmailSchedulerApi.Data;
using Microsoft.EntityFrameworkCore;
using Quartz;
using TimeZoneConverter;

namespace EmailSchedulerApi.Services
{
    public class SchedulerService
    {
        private readonly ISchedulerFactory _schedulerFactory;
        private readonly AppDbContext _db;

        public SchedulerService(ISchedulerFactory schedulerFactory, AppDbContext db)
        {
            _schedulerFactory = schedulerFactory;
            _db = db;
        }

        private static string JobKeyFor(int id) => $"job:{id}";

        public async Task ScheduleAllEnabledJobsAsync()
        {
            var scheduler = await _schedulerFactory.GetScheduler();
            var jobs = await _db.Jobs.AsNoTracking().Where(j => j.Enabled).Select(j => j.Id).ToListAsync();
            foreach (var id in jobs)
                await ScheduleJobAsync(id);
        }

        public async Task UnscheduleJobAsync(int jobId)
        {
            var scheduler = await _schedulerFactory.GetScheduler();
            await scheduler.DeleteJob(new JobKey(JobKeyFor(jobId)));
        }

        public async Task ScheduleJobAsync(int jobId)
        {
            var scheduler = await _schedulerFactory.GetScheduler();
            await scheduler.DeleteJob(new JobKey(JobKeyFor(jobId))); // replace if exists

            var job = await _db.Jobs.AsNoTracking().FirstOrDefaultAsync(j => j.Id == jobId);
            if (job == null || !job.Enabled) return;
            if (job.Schedule == null || job.Schedule.Count == 0) return;

            // build trigger
            var tzId = job.Timezone ?? "UTC";
            TimeZoneInfo tz;
            try { tz = TZConvert.GetTimeZoneInfo(tzId); } catch { tz = TimeZoneInfo.Utc; }

            var trigger = BuildTriggerFromSchedule(job.Schedule, tz, jobId);
            if (trigger == null) return;

            var detail = JobBuilder.Create<RunEmailJob>()
                .WithIdentity(JobKeyFor(jobId))
                .UsingJobData("jobId", jobId)
                .Build();

            await scheduler.ScheduleJob(detail, trigger);
        }

        private static ITrigger? BuildTriggerFromSchedule(Dictionary<string, object> schedule, TimeZoneInfo tz, int jobId)
        {
            string type = schedule.TryGetValue("type", out var t) ? (t?.ToString() ?? "") : "";
            type = type.ToLowerInvariant();

            var tb = TriggerBuilder.Create().WithIdentity($"trigger:{jobId}");
            DateTimeOffset now = DateTimeOffset.UtcNow;

            if (type == "once")
            {
                if (!schedule.TryGetValue("run_at", out var runAtObj)) return null;
                if (!DateTimeOffset.TryParse(runAtObj?.ToString(), out var runAt)) return null;
                var local = TimeZoneInfo.ConvertTime(runAt, tz);
                return tb.StartAt(local).Build();
            }

            if (type == "interval")
{
    int weeks = ToInt(schedule, "weeks");
    int days = ToInt(schedule, "days");
    int hours = ToInt(schedule, "hours");
    int minutes = ToInt(schedule, "minutes");
    int seconds = ToInt(schedule, "seconds");
    var startAt = schedule.TryGetValue("start_at", out var start) && DateTimeOffset.TryParse(start?.ToString(), out var s) ? s : now;

    // Compute a single interval in seconds
    long intervalSeconds = 0;
    if (seconds > 0) intervalSeconds = seconds;
    else if (minutes > 0) intervalSeconds = minutes * 60L;
    else if (hours > 0) intervalSeconds = hours * 3600L;
    else if (days > 0) intervalSeconds = days * 24L * 3600L;
    else if (weeks > 0) intervalSeconds = weeks * 7L * 24L * 3600L;
    else return null;

    return tb
        .StartAt(startAt)
        .WithSimpleSchedule(x => x.WithInterval(TimeSpan.FromSeconds(intervalSeconds)).RepeatForever())
        .Build();
}

            if (type == "cron")
            {
                if (schedule.TryGetValue("cron", out var exprObj) && !string.IsNullOrWhiteSpace(exprObj?.ToString()))
                {
                    var expr = exprObj!.ToString()!;
                    if (expr.Split().Length == 5) expr = "0 " + expr; // add seconds
                    return tb.WithCronSchedule(expr, x => x.InTimeZone(tz)).Build();
                }
                string minute = schedule.TryGetValue("minute", out var m) ? m?.ToString() ?? "*" : "*";
                string hour = schedule.TryGetValue("hour", out var h) ? h?.ToString() ?? "*" : "*";
                string dayOfWeek = schedule.TryGetValue("day_of_week", out var dow) ? dow?.ToString() ?? "*" : "*";
                string day = schedule.TryGetValue("day", out var d) ? d?.ToString() ?? "*" : "*";
                string month = schedule.TryGetValue("month", out var mo) ? mo?.ToString() ?? "*" : "*";
                string cron = $"0 {minute} {hour} {day} {month} {dayOfWeek}";
                return tb.WithCronSchedule(cron, x => x.InTimeZone(tz)).Build();
            }

            if (type == "daily")
            {
                var at = schedule.TryGetValue("at", out var a) ? a?.ToString() ?? "09:00" : "09:00";
                var (h, mi, s) = ParseHms(at);
                string cron = $"0 {mi} {h} * * ?";
                return tb.WithCronSchedule(cron, x => x.InTimeZone(tz)).Build();
            }

            if (type == "weekly")
            {
                var at = schedule.TryGetValue("at", out var a) ? a?.ToString() ?? "09:00" : "09:00";
                var (h, mi, s) = ParseHms(at);
                var dow = schedule.TryGetValue("dow", out var d) ? d?.ToString() ?? "MON" : "MON";
                string cron = $"0 {mi} {h} ? * {dow.ToUpper()}";
                return tb.WithCronSchedule(cron, x => x.InTimeZone(tz)).Build();
            }

            if (type == "monthly")
            {
                var at = schedule.TryGetValue("at", out var a) ? a?.ToString() ?? "09:00" : "09:00";
                var (h, mi, s) = ParseHms(at);
                int day = ToInt(schedule, "day", 1);
                string cron = $"0 {mi} {h} {day} * ?";
                return tb.WithCronSchedule(cron, x => x.InTimeZone(tz)).Build();
            }

            return null;
        }

        private static (int h, int m, int s) ParseHms(string at)
        {
            var parts = at.Split(':');
            int h = int.Parse(parts[0]);
            int m = parts.Length > 1 ? int.Parse(parts[1]) : 0;
            int s = parts.Length > 2 ? int.Parse(parts[2]) : 0;
            return (h, m, s);
        }

        private static int ToInt(Dictionary<string, object> dict, string key, int def = 0)
        {
            if (!dict.TryGetValue(key, out var v) || v == null) return def;
            if (int.TryParse(v.ToString(), out var i)) return i;
            return def;
        }
    }

    public class RunEmailJob : IJob
    {
        private readonly EmailService _emailService;
        private readonly AppDbContext _db;
        private readonly SchedulerService _schedulerService;

        public RunEmailJob(EmailService emailService, AppDbContext db, SchedulerService schedulerService)
        {
            _emailService = emailService;
            _db = db;
            _schedulerService = schedulerService;
        }

        public async Task Execute(IJobExecutionContext context)
        {
            int jobId = context.JobDetail.JobDataMap.GetInt("jobId");
            await _emailService.SendEmailForJobAsync(jobId);

            var job = await _db.Jobs.FindAsync(jobId);
            if (job != null && (!job.Enabled || (job.MaxRuns.HasValue && job.RunsDone >= job.MaxRuns.Value)))
            {
                job.Enabled = false;
                await _db.SaveChangesAsync();
                await _schedulerService.UnscheduleJobAsync(jobId);
            }
        }
    }
}
