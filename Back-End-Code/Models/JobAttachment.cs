using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace EmailSchedulerApi.Models
{
    public class JobAttachment
    {
        public int Id { get; set; }

        [Required]
        public int JobId { get; set; }

        [Required, MaxLength(255)]
        public string FileName { get; set; } = default!;

        [MaxLength(255)]
        public string? ContentType { get; set; }

        // Where the file is stored on disk (or in cloud)
        [Required]
        public string StoragePath { get; set; } = default!;

        public long Length { get; set; }

        public Job Job { get; set; } = default!;
    }
}
