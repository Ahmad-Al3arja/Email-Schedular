using EmailSchedulerApi.Data;
using EmailSchedulerApi.Dtos;
using EmailSchedulerApi.Models;
using EmailSchedulerApi.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace EmailSchedulerApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/jobs")]
    public class JobsController : ControllerBase
    {
        private readonly AppDbContext _db;
        private readonly IWebHostEnvironment _env;
        private readonly SchedulerService _scheduler;
        private readonly UserManager<ApplicationUser> _userManager;


        public JobsController(UserManager<ApplicationUser> userManager, AppDbContext db, IWebHostEnvironment env, SchedulerService scheduler)
        {
            _userManager = userManager;
            _db = db;
            _env = env;
            _scheduler = scheduler;
        }


        [HttpPost("{id:int}/attachments")]
        [RequestSizeLimit(50_000_000)] // 50 MB example
        public async Task<IActionResult> UploadAttachment(int id, List<IFormFile> files)
        {
            try
            {
                var job = await _db.Jobs.FindAsync(id);
                if (job == null) return NotFound($"Job with ID {id} not found");

                if (files == null || files.Count == 0)
                {
                    return BadRequest("No files provided");
                }

                // ensure storage folder exists
                var root = Path.Combine(_env.ContentRootPath, "Storage", "attachments", id.ToString());
                Directory.CreateDirectory(root);

                foreach (var file in files)
                {
                    if (file.Length <= 0) continue;

                    var safeName = Path.GetFileName(file.FileName);
                    var filePath = Path.Combine(root, $"{Guid.NewGuid()}_{safeName}");

                    await using (var stream = System.IO.File.Create(filePath))
                        await file.CopyToAsync(stream);

                    _db.JobAttachments.Add(new JobAttachment
                    {
                        JobId = id,
                        FileName = safeName,
                        ContentType = file.ContentType,
                        StoragePath = filePath,
                        Length = file.Length
                    });
                }

                await _db.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                // Log the exception for debugging
                Console.WriteLine($"Error in UploadAttachment for job {id}: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, $"Internal server error: {ex.Message}");
            }
        }

        // GET /api/jobs/{id}/attachments
        [HttpGet("{id:int}/attachments")]
        public async Task<IActionResult> ListAttachments(int id)
        {
            try
            {
                // Check if job exists first
                var jobExists = await _db.Jobs.AnyAsync(j => j.Id == id);
                if (!jobExists)
                {
                    return NotFound($"Job with ID {id} not found");
                }

                var list = await _db.JobAttachments
                    .Where(a => a.JobId == id)
                    .Select(a => new
                    {
                        a.Id,
                        a.FileName,
                        a.ContentType,
                        a.Length
                    })
                    .ToListAsync();

                return Ok(list);
            }
            catch (Exception ex)
            {
                // Log the exception for debugging
                Console.WriteLine($"Error in ListAttachments for job {id}: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, $"Internal server error: {ex.Message}");
            }
        }

        // GET /api/jobs/{id}/attachments/{attId}/download
        [HttpGet("{id:int}/attachments/{attId:int}/download")]
        public async Task<IActionResult> DownloadAttachment(int id, int attId)
        {
            try
            {
                var att = await _db.JobAttachments.FirstOrDefaultAsync(a => a.Id == attId && a.JobId == id);
                if (att == null) return NotFound($"Attachment with ID {attId} not found for job {id}");

                if (!System.IO.File.Exists(att.StoragePath))
                    return NotFound($"Attachment file not found on disk");

                var fileBytes = await System.IO.File.ReadAllBytesAsync(att.StoragePath);
                return File(fileBytes, att.ContentType ?? "application/octet-stream", att.FileName);
            }
            catch (Exception ex)
            {
                // Log the exception for debugging
                Console.WriteLine($"Error in DownloadAttachment for job {id}, attachment {attId}: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, $"Internal server error: {ex.Message}");
            }
        }

        // DELETE /api/jobs/{id}/attachments/{attId}
        [HttpDelete("{id:int}/attachments/{attId:int}")]
        public async Task<IActionResult> DeleteAttachment(int id, int attId)
        {
            try
            {
                var att = await _db.JobAttachments.FirstOrDefaultAsync(a => a.Id == attId && a.JobId == id);
                if (att == null) return NotFound($"Attachment with ID {attId} not found for job {id}");

                if (System.IO.File.Exists(att.StoragePath))
                    System.IO.File.Delete(att.StoragePath);

                _db.JobAttachments.Remove(att);
                await _db.SaveChangesAsync();
                return NoContent();
            }
            catch (Exception ex)
            {
                // Log the exception for debugging
                Console.WriteLine($"Error in DeleteAttachment for job {id}, attachment {attId}: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, $"Internal server error: {ex.Message}");
            }
        }




        // Test endpoint to check database and table existence
        [HttpGet("test-db")]
        public async Task<IActionResult> TestDatabase()
        {
            try
            {
                // Test basic database connection
                var canConnect = await _db.Database.CanConnectAsync();
                if (!canConnect)
                {
                    return StatusCode(500, "Cannot connect to database");
                }

                // Test if JobAttachments table exists
                bool tableExists = false;
                try
                {
                    await _db.Database.ExecuteSqlRawAsync("SELECT 1 FROM JobAttachments WHERE 1=0");
                    tableExists = true;
                }
                catch
                {
                    tableExists = false;
                }

                // If table doesn't exist, create it
                if (!tableExists)
                {
                    try
                    {
                        await _db.Database.ExecuteSqlRawAsync(@"
                            CREATE TABLE [dbo].[JobAttachments] (
                                [Id] int IDENTITY(1,1) NOT NULL,
                                [JobId] int NOT NULL,
                                [FileName] nvarchar(255) NOT NULL,
                                [ContentType] nvarchar(255) NULL,
                                [StoragePath] nvarchar(max) NOT NULL,
                                [Length] bigint NOT NULL,
                                CONSTRAINT [PK_JobAttachments] PRIMARY KEY ([Id]),
                                CONSTRAINT [FK_JobAttachments_Jobs_JobId] FOREIGN KEY ([JobId]) REFERENCES [Jobs] ([Id]) ON DELETE CASCADE
                            );
                            CREATE INDEX [IX_JobAttachments_JobId] ON [JobAttachments] ([JobId]);
                        ");
                        tableExists = true;
                    }
                    catch (Exception createEx)
                    {
                        return StatusCode(500, new
                        {
                            Error = $"Failed to create JobAttachments table: {createEx.Message}",
                            StackTrace = createEx.StackTrace,
                            Message = "Table creation failed"
                        });
                    }
                }
                
                // Test if we can query JobAttachments
                var attachmentCount = await _db.JobAttachments.CountAsync();
                
                return Ok(new
                {
                    DatabaseConnected = canConnect,
                    JobAttachmentsTableExists = tableExists,
                    JobAttachmentsCount = attachmentCount,
                    Message = "Database test successful"
                });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    Error = ex.Message,
                    StackTrace = ex.StackTrace,
                    Message = "Database test failed"
                });
            }
        }

        [Authorize]
        [HttpGet]
        public async Task<ActionResult<IEnumerable<Job>>> GetJobs()
        {
            var user = await _userManager.GetUserAsync(User);
            if (user == null) return Unauthorized();
            var jobs = await _db.Jobs
                .Where(j => j.UserId == user.Id) // comment out if admins need all
                .ToListAsync();
            return Ok(jobs);
        }

        [HttpPost]
        public async Task<ActionResult> CreateJob([FromBody] JobDto dto)
        {
            var user = await _userManager.GetUserAsync(User); // current logged-in user
            if (user == null) return Unauthorized();
            var entity = new Job
            {
                Name = dto.Name,
                FromAddr = dto.FromAddr,
                ToAddrs = dto.ToAddrs ?? new(),
                CcAddrs = dto.CcAddrs ?? new(),
                Subject = dto.Subject,
                Body = dto.Body,
                SmtpAccountId = dto.SmtpAccountId,
                UserId = user.Id,
                MaxRuns = dto.MaxRuns,
                RunsDone = dto.RunsDone,
                Enabled = dto.Enabled,
                Timezone = dto.Timezone ?? "UTC",
                Schedule = dto.Schedule ?? new()
            };
            _db.Jobs.Add(entity);
            await _db.SaveChangesAsync();
            if (entity.Enabled) await _scheduler.ScheduleJobAsync(entity.Id);
            string userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            Console.WriteLine($"UUUUUUUUUUUser : {userId}");
            return Created($"/api/jobs/{entity.Id}", new { message = "Job created successfully", id = entity.Id });
        }

        [HttpPatch("{id:int}")]
        public async Task<ActionResult> UpdateJob(int id, [FromBody] JobDto dto)
        {
            var entity = await _db.Jobs.FindAsync(id);
            if (entity == null) return NotFound(new { detail = "Job not found" });

            entity.Name = dto.Name;
            entity.FromAddr = dto.FromAddr;
            entity.ToAddrs = dto.ToAddrs ?? new();
            entity.CcAddrs = dto.CcAddrs ?? new();
            entity.Subject = dto.Subject;
            entity.Body = dto.Body;
            entity.SmtpAccountId = dto.SmtpAccountId;
            entity.MaxRuns = dto.MaxRuns;
            entity.RunsDone = dto.RunsDone;
            entity.Enabled = dto.Enabled;
            entity.Timezone = dto.Timezone ?? "UTC";
            entity.Schedule = dto.Schedule ?? new();

            await _db.SaveChangesAsync();

            if (entity.Enabled) await _scheduler.ScheduleJobAsync(entity.Id);
            else await _scheduler.UnscheduleJobAsync(entity.Id);

            return Ok(new { message = "Job updated successfully" });
        }

        [HttpDelete("{id:int}")]
        public async Task<ActionResult> DeleteJob(int id)
        {
            var entity = await _db.Jobs.FindAsync(id);
            if (entity == null) return NotFound(new { detail = "Job not found" });

            _db.Jobs.Remove(entity);
            await _db.SaveChangesAsync();
            await _scheduler.UnscheduleJobAsync(id);

            return Ok(new { message = "Job deleted successfully" });
        }

        [HttpPatch("{id:int}/enabled")]
        public async Task<ActionResult> ToggleEnabled(int id, [FromBody] JobToggleDto dto)
        {
            var entity = await _db.Jobs.FindAsync(id);
            if (entity == null) return NotFound(new { detail = "Job not found" });

            entity.Enabled = dto.Enabled;
            await _db.SaveChangesAsync();

            if (dto.Enabled) await _scheduler.ScheduleJobAsync(id);
            else await _scheduler.UnscheduleJobAsync(id);

            return Ok(new { id, enabled = dto.Enabled });
        }
    }
}
