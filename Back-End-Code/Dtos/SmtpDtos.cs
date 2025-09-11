using System.ComponentModel.DataAnnotations;

namespace EmailSchedulerApi.Dtos
{
    public class SmtpCreateUpdateDto
    {
        [Required] public string Name { get; set; } = "";
        [Required] public string Host { get; set; } = "";
        [Required] public int Port { get; set; }
        public bool UseTls { get; set; }
        public string? Username { get; set; }
        public string? Password { get; set; }
    }

    public class SmtpResponseDto
    {
        public int Id { get; set; }
        public string Name { get; set; } = "";
        public string Host { get; set; } = "";
        public int Port { get; set; }
        public bool UseTls { get; set; }
        public string? Username { get; set; }
    }
}
