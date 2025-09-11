using EmailSchedulerApi.Data;
using EmailSchedulerApi.Dtos;
using EmailSchedulerApi.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace EmailSchedulerApi.Controllers
{
    [Authorize]
    [ApiController]
    [Route("api/smtp-accounts")]
    public class SmtpAccountsController : ControllerBase
    {
        private readonly AppDbContext _db;
        private readonly UserManager<ApplicationUser> _userManager;


        public SmtpAccountsController(UserManager<ApplicationUser> userManager, AppDbContext db) { _userManager = userManager; _db = db; }

        [HttpGet]
        public async Task<ActionResult<IEnumerable<SmtpResponseDto>>> GetAll()
        {
            var rows = await _db.SmtpAccounts.AsNoTracking().ToListAsync();
            var result = rows.Select(r => new SmtpResponseDto
            {
                Id = r.Id, Name = r.Name, Host = r.Host, Port = r.Port, UseTls = r.UseTls, Username = r.Username
            });
            return Ok(result);
        }

        [HttpPost]
        public async Task<ActionResult<SmtpResponseDto>> Create([FromBody] SmtpCreateUpdateDto dto)
        {
            var user = await _userManager.GetUserAsync(User);
            if (user == null) return Unauthorized();
            var entity = new SmtpAccount
            {
                Name = dto.Name,
                Host = dto.Host,
                Port = dto.Port,
                UseTls = dto.UseTls,
                Username = dto.Username,
                Password = dto.Password ?? "",
                UserId = user.Id

            };
            _db.SmtpAccounts.Add(entity);
            await _db.SaveChangesAsync();
            return Created($"/api/smtp-accounts/{entity.Id}", new SmtpResponseDto
            {
                Id = entity.Id, Name = entity.Name, Host = entity.Host, Port = entity.Port, UseTls = entity.UseTls, Username = entity.Username
            });
        }

        [HttpPatch("{id:int}")]
        public async Task<ActionResult<SmtpResponseDto>> Update(int id, [FromBody] SmtpCreateUpdateDto dto)
        {
            var entity = await _db.SmtpAccounts.FindAsync(id);
            if (entity == null) return NotFound(new { detail = "SMTP account not found" });

            entity.Name = dto.Name;
            entity.Host = dto.Host;
            entity.Port = dto.Port;
            entity.UseTls = dto.UseTls;
            entity.Username = dto.Username;
            entity.Password = dto.Password ?? entity.Password;

            await _db.SaveChangesAsync();

            return Ok(new SmtpResponseDto
            {
                Id = entity.Id, Name = entity.Name, Host = entity.Host, Port = entity.Port, UseTls = entity.UseTls, Username = entity.Username
            });
        }

        [HttpDelete("{id:int}")]
        public async Task<ActionResult> Delete(int id)
        {
            bool inUse = await _db.Jobs.AnyAsync(j => j.SmtpAccountId == id);
            if (inUse) return BadRequest(new { detail = "Cannot delete SMTP account in use by jobs" });

            var entity = await _db.SmtpAccounts.FindAsync(id);
            if (entity == null) return NotFound(new { detail = "SMTP account not found" });

            _db.SmtpAccounts.Remove(entity);
            await _db.SaveChangesAsync();
            return Ok(new { message = "SMTP account deleted successfully" });
        }
    }
}
