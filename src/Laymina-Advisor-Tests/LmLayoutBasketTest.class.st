"
I check that an `LmLayoutBasket` ranks its bids with its ranking, keeps the order of equal bids, and is browsed from the best bid to the next ones and back.
"
Class {
	#name : 'LmLayoutBasketTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Advisor-Tests',
	#package : 'Laymina-Advisor-Tests'
}

{ #category : 'private' }
LmLayoutBasketTest >> basketRankedBy: aRanking [
	"Answer a basket of three bids: a slow good one, a fast fair one and a poor one."

	^ (LmLayoutBasket on: (LmGraphProfile on: LmLevel instanceCollectionHierarchy) ranking: aRanking)
		  add: (self bid: #slowGood fit: 0.9 cost: 100000000);
		  add: (self bid: #fastFair fit: 0.8 cost: 100);
		  add: (self bid: #poor fit: 0.1 cost: 10);
		  yourself
]

{ #category : 'private' }
LmLayoutBasketTest >> bid: aSymbol fit: aFit cost: aCost [

	^ LmLayoutBid
		  name: aSymbol
		  layout: LmGridLayout new
		  fit: aFit
		  cost: aCost
]

{ #category : 'tests' }
LmLayoutBasketTest >> testANewBasketIsEmpty [

	self assert: (LmLayoutBasket on: (LmGraphProfile on: LmLevel instanceCollectionHierarchy) ranking: LmBidRanking byFit) isEmpty
]

{ #category : 'tests' }
LmLayoutBasketTest >> testARankingWeighingSpeedPrefersTheFastBid [

	self assert: (self basketRankedBy: LmBidRanking byFitAndSpeed) best name equals: #fastFair
]

{ #category : 'tests' }
LmLayoutBasketTest >> testAddingABidBringsBackToTheBest [

	| basket |
	basket := self basketRankedBy: LmBidRanking byFit.
	basket next.
	basket add: (self bid: #perfect fit: 1 cost: 1).
	self assert: basket current name equals: #perfect
]

{ #category : 'tests' }
LmLayoutBasketTest >> testBestIsTheBidOfHighestFitByDefault [

	self assert: (self basketRankedBy: LmBidRanking byFit) best name equals: #slowGood
]

{ #category : 'tests' }
LmLayoutBasketTest >> testBidsAreRanked [

	self
		assert: ((self basketRankedBy: LmBidRanking byFit) bids collect: [ :each | each name ] as: Array)
		equals: #( #slowGood #fastFair #poor )
]

{ #category : 'tests' }
LmLayoutBasketTest >> testBidsOfEqualValueKeepTheirOrder [

	| basket |
	basket := LmLayoutBasket on: (LmGraphProfile on: LmLevel instanceCollectionHierarchy) ranking: LmBidRanking byFit.
	basket
		add: (self bid: #a fit: 0.5 cost: 1);
		add: (self bid: #b fit: 0.5 cost: 1);
		add: (self bid: #c fit: 0.5 cost: 1).
	self assert: (basket bids collect: [ :each | each name ] as: Array) equals: #( #a #b #c )
]

{ #category : 'tests' }
LmLayoutBasketTest >> testNextGoesDownTheRanking [

	| basket |
	basket := self basketRankedBy: LmBidRanking byFit.
	self assert: basket current name equals: #slowGood.
	self assert: basket next name equals: #fastFair.
	self assert: basket next name equals: #poor.
	self deny: basket hasNext.
	self assert: basket next name equals: #poor
]

{ #category : 'tests' }
LmLayoutBasketTest >> testPreviousGoesBackUpTheRanking [

	| basket |
	basket := self basketRankedBy: LmBidRanking byFit.
	self deny: basket hasPrevious.
	basket
		next;
		next.
	self assert: basket previous name equals: #fastFair.
	self assert: basket previous name equals: #slowGood.
	self assert: basket previous name equals: #slowGood
]
