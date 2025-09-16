using EmailSchedulerApi.Data;
using EmailSchedulerApi.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace EmailSchedulerApi.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize(Roles = "Admin")] // restrict to admins only
    public class UsersController : ControllerBase
    {
        private readonly AppDbContext _db;
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly RoleManager<IdentityRole> _roleManager;

        public UsersController(AppDbContext db, UserManager<ApplicationUser> userManager, RoleManager<IdentityRole> roleManager)
        {
            _db = db;
            _userManager = userManager;
            _roleManager = roleManager;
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

        // POST /api/users
        [HttpPost]
        public async Task<IActionResult> CreateUser([FromBody] CreateUserDto dto)
        {
            try
            {
                var user = new ApplicationUser
                {
                    Email = dto.Email,
                    UserName = dto.UserName ?? dto.Email,
                    EmailConfirmed = dto.EmailConfirmed
                };

                var result = await _userManager.CreateAsync(user, dto.Password);
                if (!result.Succeeded)
                {
                    return BadRequest(new {
                        error = "Failed to create user",
                        details = result.Errors.Select(e => e.Description).ToArray()
                    });
                }

                // Add roles safely
                if (dto.Roles?.Any() == true)
                {
                    try
                    {
                        // Ensure roles exist before adding
                        var validRoles = new List<string>();
                        foreach (var role in dto.Roles)
                        {
                            if (await _roleManager.RoleExistsAsync(role))
                            {
                                validRoles.Add(role);
                            }
                            else
                            {
                                // Create role if it doesn't exist
                                await _roleManager.CreateAsync(new IdentityRole(role));
                                validRoles.Add(role);
                            }
                        }

                        if (validRoles.Any())
                        {
                            var addRoleResult = await _userManager.AddToRolesAsync(user, validRoles);
                            if (!addRoleResult.Succeeded)
                            {
                                Console.WriteLine($"Warning: Failed to add some roles: {string.Join(", ", addRoleResult.Errors.Select(e => e.Description))}");
                            }
                        }
                    }
                    catch (Exception roleEx)
                    {
                        Console.WriteLine($"Role assignment error during user creation: {roleEx.Message}");
                        // Don't fail user creation for role issues
                    }
                }

                return Ok(new { id = user.Id, message = "User created successfully" });
            }
            catch (Exception ex)
            {
                Console.WriteLine($"CreateUser error: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, new {
                    error = "Internal server error",
                    details = ex.Message,
                    type = ex.GetType().Name
                });
            }
        }

        // PUT /api/users/{id}
        [HttpPut("{id}")]
        public async Task<IActionResult> UpdateUser(string id, [FromBody] UpdateUserDto dto)
        {
            try
            {
                var user = await _userManager.FindByIdAsync(id);
                if (user == null)
                    return NotFound(new { error = "User not found" });

                // Update basic properties
                user.Email = dto.Email;
                user.UserName = dto.UserName ?? dto.Email;
                user.EmailConfirmed = dto.EmailConfirmed;
                user.LockoutEnabled = dto.LockoutEnabled;

                // Update the user
                var updateResult = await _userManager.UpdateAsync(user);
                if (!updateResult.Succeeded)
                {
                    return BadRequest(new {
                        error = "Failed to update user",
                        details = updateResult.Errors.Select(e => e.Description).ToArray()
                    });
                }

                // Update roles safely
                try
                {
                    var currentRoles = await _userManager.GetRolesAsync(user);

                    // Only remove roles if user has any
                    if (currentRoles.Any())
                    {
                        var removeResult = await _userManager.RemoveFromRolesAsync(user, currentRoles);
                        if (!removeResult.Succeeded)
                        {
                            // Log but don't fail - sometimes roles don't exist
                            Console.WriteLine($"Warning: Failed to remove some roles: {string.Join(", ", removeResult.Errors.Select(e => e.Description))}");
                        }
                    }

                    // Add new roles if any specified
                    if (dto.Roles?.Any() == true)
                    {
                        // Ensure roles exist before adding
                        var validRoles = new List<string>();
                        foreach (var role in dto.Roles)
                        {
                            if (await _roleManager.RoleExistsAsync(role))
                            {
                                validRoles.Add(role);
                            }
                            else
                            {
                                // Create role if it doesn't exist
                                await _roleManager.CreateAsync(new IdentityRole(role));
                                validRoles.Add(role);
                            }
                        }

                        if (validRoles.Any())
                        {
                            var addResult = await _userManager.AddToRolesAsync(user, validRoles);
                            if (!addResult.Succeeded)
                            {
                                return BadRequest(new {
                                    error = "Failed to add roles",
                                    details = addResult.Errors.Select(e => e.Description).ToArray()
                                });
                            }
                        }
                    }
                }
                catch (Exception roleEx)
                {
                    // Role update failed, but user update succeeded
                    Console.WriteLine($"Role update error: {roleEx.Message}");
                    return Ok(new {
                        message = "User updated successfully, but there was an issue with role assignment",
                        warning = roleEx.Message
                    });
                }

                return Ok(new { message = "User updated successfully" });
            }
            catch (Exception ex)
            {
                Console.WriteLine($"UpdateUser error: {ex.Message}");
                Console.WriteLine($"Stack trace: {ex.StackTrace}");
                return StatusCode(500, new {
                    error = "Internal server error",
                    details = ex.Message,
                    type = ex.GetType().Name
                });
            }
        }

        // DELETE /api/users/{id}
        [HttpDelete("{id}")]
        public async Task<IActionResult> DeleteUser(string id)
        {
            try
            {
                var user = await _userManager.FindByIdAsync(id);
                if (user == null)
                    return NotFound(new { error = "User not found" });

                var result = await _userManager.DeleteAsync(user);
                if (!result.Succeeded)
                {
                    return BadRequest(new { errors = result.Errors.Select(e => e.Description) });
                }

                return Ok(new { message = "User deleted successfully" });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message });
            }
        }

        // PATCH /api/users/{id}/lockout
        [HttpPatch("{id}/lockout")]
        public async Task<IActionResult> ToggleUserLockout(string id, [FromBody] ToggleLockoutDto dto)
        {
            try
            {
                var user = await _userManager.FindByIdAsync(id);
                if (user == null)
                    return NotFound(new { error = "User not found" });

                if (dto.Lockout)
                {
                    // Lock the user for 100 years (effectively permanent)
                    var lockoutResult1 = await _userManager.SetLockoutEnabledAsync(user, true);
                    var lockoutResult2 = await _userManager.SetLockoutEndDateAsync(user, DateTimeOffset.UtcNow.AddYears(100));

                    if (!lockoutResult1.Succeeded || !lockoutResult2.Succeeded)
                    {
                        return BadRequest(new { error = "Failed to lock user" });
                    }
                }
                else
                {
                    // Unlock the user
                    var unlockResult = await _userManager.SetLockoutEndDateAsync(user, null);
                    if (!unlockResult.Succeeded)
                    {
                        return BadRequest(new { error = "Failed to unlock user" });
                    }
                }

                return Ok(new { message = dto.Lockout ? "User locked" : "User unlocked" });
            }
            catch (Exception ex)
            {
                Console.WriteLine($"ToggleUserLockout error: {ex.Message}");
                return StatusCode(500, new { error = "Internal server error", details = ex.Message });
            }
        }

        // PATCH /api/users/{id}/password
        [HttpPatch("{id}/password")]
        public async Task<IActionResult> ResetUserPassword(string id, [FromBody] ResetPasswordDto dto)
        {
            try
            {
                var user = await _userManager.FindByIdAsync(id);
                if (user == null)
                    return NotFound(new { error = "User not found" });

                // Remove the current password and add the new one
                await _userManager.RemovePasswordAsync(user);
                var result = await _userManager.AddPasswordAsync(user, dto.Password);

                if (!result.Succeeded)
                {
                    return BadRequest(new { errors = result.Errors.Select(e => e.Description) });
                }

                return Ok(new { message = "Password reset successfully" });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message });
            }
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

    public sealed class CreateUserDto
    {
        [Required, EmailAddress]
        public string Email { get; set; } = default!;

        public string? UserName { get; set; }

        [Required, MinLength(6)]
        public string Password { get; set; } = default!;

        public bool EmailConfirmed { get; set; } = false;

        public List<string> Roles { get; set; } = new();
    }

    public sealed class UpdateUserDto
    {
        [Required, EmailAddress]
        public string Email { get; set; } = default!;

        public string? UserName { get; set; }

        public bool EmailConfirmed { get; set; }

        public bool LockoutEnabled { get; set; }

        public List<string> Roles { get; set; } = new();
    }

    public sealed class ToggleLockoutDto
    {
        public bool Lockout { get; set; }
    }

    public sealed class ResetPasswordDto
    {
        [Required, MinLength(6)]
        public string Password { get; set; } = default!;
    }
}
