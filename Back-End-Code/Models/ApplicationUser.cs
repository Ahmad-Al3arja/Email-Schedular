using Microsoft.AspNetCore.Identity;

namespace EmailSchedulerApi.Models
{
    public class ApplicationUser : IdentityUser
    {
        // Custom fields go here
        public ICollection<Job> Jobs { get; set; } = new List<Job>();
        public ICollection<SmtpAccount> SmtpAccounts { get; set; } = new List<SmtpAccount>();


    }
}
