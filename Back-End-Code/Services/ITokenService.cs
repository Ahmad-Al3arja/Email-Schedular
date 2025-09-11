using EmailSchedulerApi.Models;

namespace EmailSchedulerApi.Services
{
    public interface ITokenService
    {
        string CreateToken(ApplicationUser user, out DateTime expiresAtUtc);
        Task<(string token, DateTime expiresAtUtc)> CreateTokenAsync(ApplicationUser user);
    }
}
