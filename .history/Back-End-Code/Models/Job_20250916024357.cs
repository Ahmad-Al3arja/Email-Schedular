using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace EmailSchedulerApi.Models
{
    public class Job
    {
        public int Id { get; set; }
        [Required] public string Name { get; set; } = "";
        [Required] public string FromAddr { get; set; } = "";
        [Required] public string Subject { get; set; } = "";
        public string Body { get; set; } = "";
        // public ICollection<JobAttachment> Attachments { get; set; } = new List<JobAttachment>();

        public int SmtpAccountId { get; set; }
        public SmtpAccount? SmtpAccount { get; set; }
        public string? UserId { get; set; }
        [JsonIgnore]
        public ApplicationUser? User { get; set; }
        public int? MaxRuns { get; set; }
        public int RunsDone { get; set; } = 0;
        public bool Enabled { get; set; } = true;
        public string Timezone { get; set; } = "UTC";

        // Stored JSON
        public string ToAddrsJson { get; set; } = "[]";
        public string CcAddrsJson { get; set; } = "[]";
        public string ScheduleJson { get; set; } = "{}";

        [NotMapped] public List<string> ToAddrs
        {
            get => JsonSerializer.Deserialize<List<string>>(ToAddrsJson) ?? new();
            set => ToAddrsJson = JsonSerializer.Serialize(value ?? new());
        }

        [NotMapped] public List<string> CcAddrs
        {
            get => JsonSerializer.Deserialize<List<string>>(CcAddrsJson) ?? new();
            set => CcAddrsJson = JsonSerializer.Serialize(value ?? new());
        }

        [NotMapped] public Dictionary<string, object> Schedule
        {
            get => JsonSerializer.Deserialize<Dictionary<string, object>>(ScheduleJson) ?? new();
            set => ScheduleJson = JsonSerializer.Serialize(value ?? new());
        }
    }
}
