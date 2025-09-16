using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;
using EmailSchedulerApi.DTOs;
using EmailSchedulerApi.Models;
using EmailSchedulerApi.Services;

namespace EmailSchedulerApi.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class AuthController : ControllerBase
    {
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly SignInManager<ApplicationUser> _signInManager;
        private readonly ITokenService _tokens;

        public AuthController(
            UserManager<ApplicationUser> userManager,
            SignInManager<ApplicationUser> signInManager,
            ITokenService tokens)
        {
            _userManager = userManager;
            _signInManager = signInManager;
            _tokens = tokens;
        }

        [HttpPost("register")]
        public async Task<IActionResult> Register([FromBody] RegisterDto dto)
        {
            // Debug logging
            Console.WriteLine($"Register request received - Email: {dto?.Email}, Password length: {dto?.Password?.Length}");
            
            if (dto == null)
            {
                Console.WriteLine("DTO is null");
                return BadRequest(new { message = "Invalid request data" });
            }

            if (string.IsNullOrEmpty(dto.Email) || string.IsNullOrEmpty(dto.Password))
            {
                Console.WriteLine("Email or password is null/empty");
                return BadRequest(new { message = "Email and password are required" });
            }

            var exists = await _userManager.FindByEmailAsync(dto.Email);
            if (exists != null)
            {
                Console.WriteLine($"Email {dto.Email} already exists");
                return BadRequest(new { message = "Email already registered" });
            }

            var user = new ApplicationUser { UserName = dto.Email, Email = dto.Email, EmailConfirmed = true };
            var result = await _userManager.CreateAsync(user, dto.Password);
            if (!result.Succeeded)
            {
                Console.WriteLine($"User creation failed: {string.Join(", ", result.Errors.Select(e => e.Description))}");
                return BadRequest(new { errors = result.Errors.Select(e => e.Description) });
            }

            Console.WriteLine($"User {dto.Email} created successfully");
            var (token, exp) = await _tokens.CreateTokenAsync(user);
            return Ok(new AuthResponseDto { Token = token, ExpiresAtUtc = exp, Email = user.Email! });
        }

        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginDto dto)
        {
            // Debug logging
            Console.WriteLine($"Login request received - Email: {dto?.Email}, Password length: {dto?.Password?.Length}");
            
            if (dto == null)
            {
                Console.WriteLine("Login DTO is null");
                return BadRequest(new { message = "Invalid request data" });
            }

            if (string.IsNullOrEmpty(dto.Email) || string.IsNullOrEmpty(dto.Password))
            {
                Console.WriteLine("Email or password is null/empty");
                return BadRequest(new { message = "Email and password are required" });
            }

            var user = await _userManager.FindByEmailAsync(dto.Email);
            if (user == null)
            {
                Console.WriteLine($"User with email {dto.Email} not found");
                return Unauthorized(new { message = "Invalid credentials" });
            }

            Console.WriteLine($"User found: {user.Email}, checking password...");
            var result = await _signInManager.CheckPasswordSignInAsync(user, dto.Password, lockoutOnFailure: true);
            if (!result.Succeeded)
            {
                Console.WriteLine($"Password check failed for user {dto.Email}. Result: {result}");
                return Unauthorized(new { message = "Invalid credentials" });
            }

            Console.WriteLine($"Login successful for user {dto.Email}");
            var (token, exp) = await _tokens.CreateTokenAsync(user);
            return Ok(new AuthResponseDto { Token = token, ExpiresAtUtc = exp, Email = user.Email!, UserId = user.Id});
        }

        [Authorize]
        [HttpGet("me")]
        public IActionResult Me()
        {
            var email = User.Claims.FirstOrDefault(c =>
                c.Type == ClaimTypes.Email ||
                c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Email
            )?.Value;

            return Ok(new
            {
                id = User.FindFirstValue(ClaimTypes.NameIdentifier),
                name = User.Identity?.Name,
                email
            });
        }
    }
}
