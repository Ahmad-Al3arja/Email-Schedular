using System.ComponentModel.DataAnnotations;

namespace EmailSchedulerApi.Models
{
    public class SmtpAccount
    {
        public int Id { get; set; }
        [Required] public string Name { get; set; } = "";
        [Required] public string Host { get; set; } = "";
        [Required] public int Port { get; set; } = 25;
        public bool UseTls { get; set; } = false;
        public string? Username { get; set; }
        public string? Password { get; set; } // stored but never returned in responses
        public string? UserId { get; set; }                  // nvarchar(450) -> AspNetUsers.Id
        public ApplicationUser? User { get; set; }
    }
}
