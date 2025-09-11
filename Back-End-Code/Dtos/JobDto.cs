using System.ComponentModel.DataAnnotations;

namespace EmailSchedulerApi.Dtos
{
    public class JobDto
    {
        [Required] public string Name { get; set; } = "";
        [Required] public string FromAddr { get; set; } = "";
        public List<string> ToAddrs { get; set; } = new();
        public List<string> CcAddrs { get; set; } = new();
        public string Subject { get; set; } = "";
        public string Body { get; set; } = "";
        public int SmtpAccountId { get; set; }
        public int? MaxRuns { get; set; } = 0;
        public int RunsDone { get; set; } = 0;
        public bool Enabled { get; set; } = true;
        public string Timezone { get; set; } = "UTC";
        public Dictionary<string, object> Schedule { get; set; } = new();
    }

    public class JobToggleDto
    {
        public bool Enabled { get; set; }
    }
}
