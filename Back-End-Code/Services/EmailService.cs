using System.Net;
using System.Net.Mail;
using System.Net.Mime;
using EmailSchedulerApi.Data;
using Microsoft.EntityFrameworkCore;

namespace EmailSchedulerApi.Services
{
    public class EmailService
    {
        private readonly AppDbContext _db;
        public EmailService(AppDbContext db) { _db = db; }

        public async Task<bool> SendEmailForJobAsync(int jobId, CancellationToken ct = default)
        {
            // Load job + attachments + smtp
            var job = await _db.Jobs
                .AsNoTracking()
                .FirstOrDefaultAsync(j => j.Id == jobId, ct);
            if (job == null || !job.Enabled) return false;

            var smtp = await _db.SmtpAccounts
                .AsNoTracking()
                .FirstOrDefaultAsync(x => x.Id == job.SmtpAccountId, ct);
            if (smtp == null) return false;

            // Load attachments (separately to keep your current AsNoTracking usage)
            var atts = await _db.JobAttachments
                .AsNoTracking()
                .Where(a => a.JobId == jobId)
                .ToListAsync(ct);

            try
            {
                using var msg = new MailMessage
                {
                    From = new MailAddress(job.FromAddr),
                    Subject = job.Subject ?? "",
                    Body = job.Body ?? "",
                    IsBodyHtml = true
                };

                foreach (var to in job.ToAddrs) msg.To.Add(to);
                foreach (var cc in job.CcAddrs) msg.CC.Add(cc);

                // ? Attach files
                foreach (var a in atts)
                {
                    if (string.IsNullOrWhiteSpace(a.StoragePath)) continue;
                    if (!File.Exists(a.StoragePath)) continue;

                    // Prefer content type if known, otherwise fall back
                    var mediaType = a.ContentType ?? MediaTypeNames.Application.Octet;

                    // Create attachment from file path (disposes with MailMessage)
                    var attachment = new Attachment(a.StoragePath, mediaType)
                    {
                        Name = a.FileName // nice name as shown in email client
                    };
                    msg.Attachments.Add(attachment);
                }

                using var client = new SmtpClient(smtp.Host, smtp.Port)
                {
                    EnableSsl = smtp.UseTls,
                    DeliveryMethod = SmtpDeliveryMethod.Network,
                    Credentials = (!string.IsNullOrWhiteSpace(smtp.Username) && !string.IsNullOrWhiteSpace(smtp.Password))
                        ? new NetworkCredential(smtp.Username, smtp.Password)
                        : CredentialCache.DefaultNetworkCredentials,
                    Timeout = 1000 * 60 // 60s; tweak as needed
                };

                await client.SendMailAsync(msg, ct);

                // update runs
                var entity = await _db.Jobs.FirstAsync(j => j.Id == jobId, ct);
                entity.RunsDone += 1;
                await _db.SaveChangesAsync(ct);

                // enforce max runs
                if (entity.MaxRuns.HasValue && entity.RunsDone >= entity.MaxRuns.Value)
                {
                    entity.Enabled = false;
                    await _db.SaveChangesAsync(ct);
                }

                return true;
            }
            catch
            {
                // TODO: consider logging the exception
                return false;
            }
        }

    }
}
