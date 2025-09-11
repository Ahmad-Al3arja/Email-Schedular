using EmailSchedulerApi.Data;
using EmailSchedulerApi.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace EmailSchedulerApi.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = "Admin")] // restrict to admins only
    public class UsersController : ControllerBase
    {
        private readonly AppDbContext _db;

        public UsersController(AppDbContext db)
        {
            _db = db;
        }

        // GET /api/users?search=&page=1&pageSize=20
        [HttpGet]
        public async Task<IActionResult> GetUsers([FromQuery] string? search, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
        {
            if (page < 1) page = 1;
            if (pageSize < 1 || pageSize > 200) pageSize = 20;

            var q = _db.Users.AsNoTracking();

            if (!string.IsNullOrWhiteSpace(search))
            {
                var s = search.Trim();
                q = q.Where(u =>
                    (u.Email != null && u.Email.Contains(s)) ||
                    (u.UserName != null && u.UserName.Contains(s)) ||
                    (u.Id != null && u.Id.Contains(s)) ||
                    (u.PhoneNumber != null && u.PhoneNumber.Contains(s)));
            }

            var total = await q.CountAsync();

            var users = await q
                .OrderBy(u => u.Email)
                .Skip((page - 1) * pageSize)
                .Take(pageSize)
                .Select(u => new
                {
                    u.Id,
                    u.Email,
                    u.UserName,
                    u.PhoneNumber,
                    u.EmailConfirmed,
                    u.LockoutEnabled
                })
                .ToListAsync();

            // Fetch roles for the page in one query (no N+1)
            var ids = users.Select(u => u.Id).ToList();

            var rolesMap = await (
                from ur in _db.UserRoles
                join r in _db.Roles on ur.RoleId equals r.Id
                where ids.Contains(ur.UserId)
                group r.Name by ur.UserId into g
                select new { UserId = g.Key, Roles = g.ToList() }
            ).ToDictionaryAsync(x => x.UserId, x => (IList<string>)x.Roles);

            var items = users.Select(u => new UserListItemDto
            {
                Id = u.Id,
                Email = u.Email,
                UserName = u.UserName,
                PhoneNumber = u.PhoneNumber,
                EmailConfirmed = u.EmailConfirmed,
                LockoutEnabled = u.LockoutEnabled,
                Roles = rolesMap.TryGetValue(u.Id, out var r) ? r : new List<string>()
            });

            return Ok(new PagedResult<UserListItemDto>
            {
                Total = total,
                Page = page,
                PageSize = pageSize,
                Items = items.ToList()
            });
        }
    }

    // Simple response DTOs
    public sealed class UserListItemDto
    {
        public string Id { get; set; } = default!;
        public string? Email { get; set; }
        public string? UserName { get; set; }
        public string? PhoneNumber { get; set; }
        public bool EmailConfirmed { get; set; }
        public bool LockoutEnabled { get; set; }
        public IList<string> Roles { get; set; } = new List<string>();
    }

    public sealed class PagedResult<T>
    {
        public int Total { get; set; }
        public int Page { get; set; }
        public int PageSize { get; set; }
        public List<T> Items { get; set; } = new();
    }
}
