// Data/AppDbContext.cs
using EmailSchedulerApi.Models;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace EmailSchedulerApi.Data
{
    // IMPORTANT: inherit IdentityDbContext<ApplicationUser>
    public class AppDbContext : IdentityDbContext<ApplicationUser>
    {
        public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

        public DbSet<SmtpAccount> SmtpAccounts => Set<SmtpAccount>();
        public DbSet<Job> Jobs => Set<Job>();
        // public DbSet<JobAttachment> JobAttachments => Set<JobAttachment>();


        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            modelBuilder.Entity<SmtpAccount>(e =>
            {
                e.Property(x => x.Name).IsRequired();
                e.Property(x => x.Host).IsRequired();
                e.Property(x => x.Port).IsRequired();

                e.HasOne(a => a.User)
                 .WithMany(u => u.SmtpAccounts)
                 .HasForeignKey(a => a.UserId)
                 .OnDelete(DeleteBehavior.Restrict);
            });

            modelBuilder.Entity<Job>(e =>
            {
                e.Property(x => x.Name).IsRequired();
                e.Property(x => x.FromAddr).IsRequired();
                e.Property(x => x.ToAddrsJson).HasColumnName("ToAddrs");
                e.Property(x => x.CcAddrsJson).HasColumnName("CcAddrs");
                e.Property(x => x.ScheduleJson).HasColumnName("Schedule");

                e.HasOne(j => j.User)
                 .WithMany(u => u.Jobs)
                 .HasForeignKey(j => j.UserId)
                 .OnDelete(DeleteBehavior.Restrict); 
                                          
            
            });
            // modelBuilder.Entity<JobAttachment>(e =>
            // {
            //     e.Property(x => x.FileName).IsRequired().HasMaxLength(255);
            //     e.Property(x => x.StoragePath).IsRequired();

            //     e.HasOne(a => a.Job)
            //      .WithMany(j => j.Attachments)
            //      .HasForeignKey(a => a.JobId)
            //      .OnDelete(DeleteBehavior.Cascade);
            // });
        }
    }
}
