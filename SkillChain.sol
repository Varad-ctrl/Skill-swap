// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "hardhat/console.sol";

contract SkillChain {
    // --- STATE VARIABLES ---

    uint256 public skillCount;
    uint256 public jobCount;

    // --- STRUCTS ---

    struct Profile {
        address wallet;
        string name;
        string bio;
        string ipfsImageHash; // For profile picture
        uint[] createdSkillIds;
        uint[] reviewsReceived; // ids
    }

    struct Skill {
        uint id;
        address provider;
        string title;
        string description;
        uint rate; // Per hour in WEI (e.g., 1 ETH = 1e18 WEI)
        bool isActive;
    }
    
    enum JobStatus { Open, Funded, Submitted, Completed, Canceled }

    struct Job {
        uint id;
        address client;
        address provider;
        uint skillId;
        uint amount; // Escrow amount
        JobStatus status;
        string ipfsDetailsHash;
    }

    struct Review {
        uint id;
        uint jobId;
        address from;
        address to;
        uint rating; // 1-5
        string ipfsCommentHash;
    }

    // --- MAPPINGS ---

    mapping(address => Profile) public profiles;
    mapping(uint => Skill) public skills;
    mapping(uint => Job) public jobs;
    mapping(uint => Review) public reviews;
    mapping(uint => uint) public reviewCount; // Tracks review IDs

    // --- EVENTS ---

    event ProfileCreated(address indexed user, string name);
    event SkillListed(uint indexed skillId, address indexed provider, uint rate);
    event JobCreated(uint indexed jobId, address indexed client, address indexed provider, uint amount);
    event JobStatusChanged(uint indexed jobId, JobStatus newStatus);
    event ReviewLeft(uint reviewId, uint indexed jobId, address indexed from, address indexed to, uint rating);


    // --- FUNCTIONS ---

    // === Profile Management ===
    function createOrUpdateProfile(string memory _name, string memory _bio, string memory _ipfsImageHash) public {
        Profile storage userProfile = profiles[msg.sender];
        userProfile.wallet = msg.sender;
        userProfile.name = _name;
        userProfile.bio = _bio;
        userProfile.ipfsImageHash = _ipfsImageHash;
        emit ProfileCreated(msg.sender, _name);
    }
    
    function getProfile(address _user) public view returns (Profile memory) {
        return profiles[_user];
    }

    // === Skill Management ===
    function listSkill(string memory _title, string memory _description, uint _rate) public {
        require(bytes(profiles[msg.sender].name).length > 0, "Must have a profile to list a skill");
        skillCount++;
        skills[skillCount] = Skill(skillCount, msg.sender, _title, _description, _rate, true);
        profiles[msg.sender].createdSkillIds.push(skillCount);
        emit SkillListed(skillCount, msg.sender, _rate);
    }

    function getAllSkills() public view returns (Skill[] memory) {
        uint activeSkillCount = 0;
        for(uint i = 1; i <= skillCount; i++) {
            if(skills[i].isActive) {
               activeSkillCount++;
            }
        }
        
        Skill[] memory activeSkills = new Skill[](activeSkillCount);
        uint currentIndex = 0;
        for(uint i = 1; i <= skillCount; i++) {
            if(skills[i].isActive) {
               activeSkills[currentIndex] = skills[i];
               currentIndex++;
            }
        }

        return activeSkills;
    }

    // === Job & Escrow Management ===
    function createJob(uint _skillId, string memory _ipfsDetailsHash) public payable {
        Skill storage skill = skills[_skillId];
        require(skill.isActive, "Skill is not active");
        require(skill.provider != msg.sender, "Cannot hire yourself");
        require(msg.value > 0, "Must send ETH to fund the escrow");
        
        jobCount++;
        jobs[jobCount] = Job(
            jobCount,
            msg.sender,
            skill.provider,
            _skillId,
            msg.value, // Escrow amount is the value sent with the transaction
            JobStatus.Funded,
            _ipfsDetailsHash
        );
        emit JobCreated(jobCount, msg.sender, skill.provider, msg.value);
    }

    function submitWork(uint _jobId) public {
        Job storage job = jobs[_jobId];
        require(job.provider == msg.sender, "Only the provider can submit work");
        require(job.status == JobStatus.Funded, "Job must be in Funded state");
        job.status = JobStatus.Submitted;
        emit JobStatusChanged(_jobId, JobStatus.Submitted);
    }

    function confirmCompletion(uint _jobId) public {
        Job storage job = jobs[_jobId];
        require(job.client == msg.sender, "Only the client can confirm completion");
        require(job.status == JobStatus.Submitted, "Work must be submitted first");
        
        job.status = JobStatus.Completed;
        
        // --- PAYMENT FIX ---
        // The previous code was correct, but this is a more robust way to handle the transfer.
        // It ensures that if the transfer fails for any reason (like a recipient contract
        // that can't accept ETH), the entire transaction will revert.
        address payable providerAddress = payable(job.provider);
        (bool sent, ) = providerAddress.call{value: job.amount}("");
        require(sent, "Failed to send Ether");

        emit JobStatusChanged(_jobId, JobStatus.Completed);
    }
    
    function getAllJobsForUser(address _user) public view returns (Job[] memory) {
        uint userJobCount = 0;
        for (uint i = 1; i <= jobCount; i++) {
            if (jobs[i].client == _user || jobs[i].provider == _user) {
                userJobCount++;
            }
        }
        
        Job[] memory userJobs = new Job[](userJobCount);
        uint currentIndex = 0;
        for (uint i = 1; i <= jobCount; i++) {
            if (jobs[i].client == _user || jobs[i].provider == _user) {
                userJobs[currentIndex] = jobs[i];
                currentIndex++;
            }
        }
        return userJobs;
    }

    // === Review Management ===
    function leaveReview(uint _jobId, uint _rating, string memory _ipfsCommentHash) public {
        Job memory job = jobs[_jobId];
        require(job.status == JobStatus.Completed, "Job must be completed to leave a review");
        require(msg.sender == job.client || msg.sender == job.provider, "Must be client or provider to review");
        
        reviewCount[_jobId]++;
        uint reviewId = reviewCount[_jobId];
        
        address reviewRecipient = (msg.sender == job.client) ? job.provider : job.client;

        reviews[reviewId] = Review(reviewId, _jobId, msg.sender, reviewRecipient, _rating, _ipfsCommentHash);
        profiles[reviewRecipient].reviewsReceived.push(reviewId);

        emit ReviewLeft(reviewId, _jobId, msg.sender, reviewRecipient, _rating);
    }
}
