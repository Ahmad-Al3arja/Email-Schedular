-- Create JobAttachments table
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

-- Create index on JobId
CREATE INDEX [IX_JobAttachments_JobId] ON [JobAttachments] ([JobId]);
