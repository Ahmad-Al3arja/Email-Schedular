using EmailSchedulerApi.Data;
using EmailSchedulerApi.Models;
using EmailSchedulerApi.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Quartz;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

// ===== Connection string =====
var connStr =
    builder.Configuration.GetConnectionString("DefaultConnection")
    ?? builder.Configuration.GetConnectionString("SqlServer")
    ?? "Server=(localdb)\\MSSQLLocalDB;Database=EmailScheduler;Trusted_Connection=True;TrustServerCertificate=True;";

// ===== Single DbContext (must inherit IdentityDbContext<ApplicationUser>) =====
builder.Services.AddDbContext<AppDbContext>(opt => opt.UseSqlServer(connStr));

// ===== Identity over the SAME context =====
builder.Services
    .AddIdentityCore<ApplicationUser>(opt =>
    {
        opt.User.RequireUniqueEmail = true;
        opt.Password.RequireNonAlphanumeric = false;
        opt.Password.RequireUppercase = false;
        opt.Password.RequireLowercase = false;
        opt.Password.RequireDigit = false;
        opt.Password.RequiredLength = 6;
    })
    .AddRoles<IdentityRole>()
    .AddEntityFrameworkStores<AppDbContext>()
    .AddSignInManager()
    .AddUserManager<UserManager<ApplicationUser>>()
    .AddRoleManager<RoleManager<IdentityRole>>();

// ===== JWT =====
var jwtKey = builder.Configuration["Jwt:Key"] ?? "CHANGE_ME_TO_LONG_RANDOM_SECRET";
var jwtIssuer = builder.Configuration["Jwt:Issuer"] ?? "EmailSchedulerApi";
var jwtAudience = builder.Configuration["Jwt:Audience"] ?? "EmailSchedulerApiClient";
var signingKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey));

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.RequireHttpsMetadata = false; // dev only
        options.SaveToken = true;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateIssuerSigningKey = true,
            ValidateLifetime = true,
            ClockSkew = TimeSpan.Zero,
            ValidIssuer = jwtIssuer,
            ValidAudience = jwtAudience,
            IssuerSigningKey = signingKey
        };
    });


builder.WebHost.ConfigureKestrel(options =>
{
    options.ListenAnyIP(5258);
});

builder.Services.AddAuthorization();

// Token service
builder.Services.AddScoped<ITokenService, JwtTokenService>();

// Controllers / Swagger
builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.PropertyNamingPolicy = null; // Keep original property names
        options.JsonSerializerOptions.WriteIndented = true;
    });
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Description = "Enter 'Bearer {token}'",
        Name = "Authorization",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.ApiKey,
        Scheme = "Bearer"
    });
    c.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

builder.Services.AddCors(options =>
{
    options.AddDefaultPolicy(policy =>
        policy.WithOrigins(
            "http://localhost:8080",           // Local development
            "http://127.0.0.1:8080",          // Local development
            "http://192.168.1.16:8080",       // Network access
            "http://localhost:8090",           // Flutter web port
            "http://127.0.0.1:8090",          // Flutter web port
            "http://192.168.1.16:8090",       // Flutter web network access
            "http://localhost:3000",           // Additional local port
            "http://127.0.0.1:3000"           // Additional local port
        )
        .AllowAnyHeader()
        .AllowAnyMethod()
        .AllowCredentials());
});

// Quartz (if you add jobs, configure them here)
builder.Services.AddQuartz(q => { /* your jobs/triggers */ });
builder.Services.AddQuartzHostedService(q => q.WaitForJobsToComplete = true);

// App services
builder.Services.AddScoped<EmailService>();
builder.Services.AddScoped<SchedulerService>();



var app = builder.Build();

// ===== Apply pending migrations ONCE (AppDbContext) and schedule =====
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    db.Database.Migrate(); // creates/updates schema for Identity + your entities

    var scheduler = scope.ServiceProvider.GetRequiredService<SchedulerService>();
    await scheduler.ScheduleAllEnabledJobsAsync();
    
    // Seed admin user
    await AdminUserSeeder.SeedAdminUser(app.Services);
}



app.UseSwagger();
app.UseSwaggerUI();

app.UseCors();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();

// Admin User Seeder
public static class AdminUserSeeder
{
    public static async Task SeedAdminUser(IServiceProvider serviceProvider)
    {
        using var scope = serviceProvider.CreateScope();
        var userManager = scope.ServiceProvider.GetRequiredService<UserManager<ApplicationUser>>();
        var roleManager = scope.ServiceProvider.GetRequiredService<RoleManager<IdentityRole>>();

        // Create Admin role if it doesn't exist
        if (!await roleManager.RoleExistsAsync("Admin"))
        {
            await roleManager.CreateAsync(new IdentityRole("Admin"));
        }

        // Check if admin user already exists
        var adminUser = await userManager.FindByEmailAsync("faisal@faisal.com");
        if (adminUser == null)
        {
            // Create admin user
            adminUser = new ApplicationUser
            {
                UserName = "faisal@faisal.com",
                Email = "faisal@faisal.com",
                EmailConfirmed = true
            };

            var result = await userManager.CreateAsync(adminUser, "123456admin");
            if (result.Succeeded)
            {
                // Assign Admin role
                await userManager.AddToRoleAsync(adminUser, "Admin");
                Console.WriteLine("Admin user created successfully!");
            }
            else
            {
                Console.WriteLine("Failed to create admin user: " + string.Join(", ", result.Errors.Select(e => e.Description)));
            }
        }
        else
        {
            // Ensure user has Admin role
            if (!await userManager.IsInRoleAsync(adminUser, "Admin"))
            {
                await userManager.AddToRoleAsync(adminUser, "Admin");
                Console.WriteLine("Admin role assigned to existing user!");
            }
            else
            {
                Console.WriteLine("Admin user already exists with Admin role!");
            }
        }
    }
}
